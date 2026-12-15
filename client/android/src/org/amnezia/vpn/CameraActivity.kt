package org.amnezia.vpn

import android.Manifest
import android.annotation.SuppressLint
import android.content.pm.PackageManager
import android.os.Bundle
import android.util.Size
import android.view.MotionEvent.ACTION_DOWN
import android.view.MotionEvent.ACTION_UP
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts.RequestPermission
import androidx.camera.core.CameraSelector
import androidx.camera.core.FocusMeteringAction
import androidx.camera.core.FocusMeteringAction.FLAG_AE
import androidx.camera.core.FocusMeteringAction.FLAG_AF
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.MultiFormatReader
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.ReaderException
import com.google.zxing.common.HybridBinarizer
import java.util.concurrent.Executors
import org.amnezia.vpn.databinding.CameraPreviewBinding
import org.amnezia.vpn.qt.QtAndroidController

class CameraActivity : ComponentActivity() {

    private lateinit var viewBinding: CameraPreviewBinding
    private lateinit var cameraProvider: ProcessCameraProvider
    private val analysisExecutor = Executors.newSingleThreadExecutor()
    private var isDenoisedFrame = false
    private val qrReader = MultiFormatReader().apply {
        setHints(
            mapOf(
                DecodeHintType.POSSIBLE_FORMATS to listOf(BarcodeFormat.QR_CODE),
                DecodeHintType.TRY_HARDER to true,
                DecodeHintType.ALSO_INVERTED to true
            )
        )
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        viewBinding = CameraPreviewBinding.inflate(layoutInflater)
        setContentView(viewBinding.root)

        checkPermissions(onSuccess = ::startCamera, onFail = ::finish)
    }

    override fun onDestroy() {
        analysisExecutor.shutdown()
        super.onDestroy()
    }

    private fun checkPermissions(onSuccess: () -> Unit, onFail: () -> Unit) {
        if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            onSuccess()
        } else {
            val requestPermissionLauncher =
                registerForActivityResult(RequestPermission()) { isGranted ->
                    if (isGranted) {
                        Toast.makeText(this, localized().getText(R.string.cameraGranted), Toast.LENGTH_SHORT).show()
                        onSuccess()
                    } else {
                        Toast.makeText(this, localized().getText(R.string.cameraDenied), Toast.LENGTH_SHORT).show()
                        onFail()
                    }
                }
            requestPermissionLauncher.launch(Manifest.permission.CAMERA)
        }
    }

    private fun startCamera() {
        val cameraProviderFuture = ProcessCameraProvider.getInstance(this)

        cameraProviderFuture.addListener({
            cameraProvider = cameraProviderFuture.get()
            bindPreview()
            bindImageAnalysis()
        }, ContextCompat.getMainExecutor(this))
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun bindPreview() {
        val viewFinder = viewBinding.viewFinder
        val preview = Preview.Builder().build().also {
            it.setSurfaceProvider(viewFinder.surfaceProvider)
        }

        val camera = cameraProvider.bindToLifecycle(this, CameraSelector.DEFAULT_BACK_CAMERA, preview)

        viewFinder.setOnTouchListener { _, motionEvent ->
            when (motionEvent.action) {
                ACTION_DOWN -> true
                ACTION_UP -> {
                    val point = viewFinder
                        .meteringPointFactory.createPoint(motionEvent.x, motionEvent.y)

                    val action = FocusMeteringAction
                        .Builder(point, FLAG_AF or FLAG_AE).build()

                    camera.cameraControl.startFocusAndMetering(action)
                    true
                }

                else -> false
            }
        }
    }

    private fun bindImageAnalysis() {
        val imageAnalysis = ImageAnalysis.Builder()
            .setResolutionSelector(
                ResolutionSelector.Builder()
                    .setResolutionStrategy(
                        ResolutionStrategy(
                            Size(1280, 720),
                            ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER
                        )
                    )
                    .build()
            )
            .build()

        cameraProvider.bindToLifecycle(this, CameraSelector.DEFAULT_BACK_CAMERA, imageAnalysis)

        val checkedCodes = hashSetOf<String>()

        imageAnalysis.setAnalyzer(analysisExecutor) { imageProxy ->
            val code = imageProxy.use(::readQrCode)
            if (!code.isNullOrEmpty() && checkedCodes.add(code)) {
                mainExecutor.execute {
                    if (!isDestroyed && QtAndroidController.decodeQrCode(code)) stopCamera()
                }
            }
        }
    }

    private fun readQrCode(image: ImageProxy): String? {
        val plane = image.planes[0]
        val luminance = ByteArray(plane.buffer.remaining()).also { plane.buffer.get(it) }
        isDenoisedFrame = !isDenoisedFrame
        val source = if (isDenoisedFrame) {
            halvedSource(luminance, plane.rowStride, image.width / 2, image.height / 2)
        } else {
            PlanarYUVLuminanceSource(
                luminance, plane.rowStride, image.height, 0, 0, image.width, image.height, false
            )
        }
        return try {
            qrReader.decodeWithState(BinaryBitmap(HybridBinarizer(source))).text
        } catch (_: ReaderException) {
            null
        } finally {
            qrReader.reset()
        }
    }

    private fun halvedSource(luminance: ByteArray, rowStride: Int, width: Int, height: Int): PlanarYUVLuminanceSource {
        fun brightness(index: Int) = luminance[index].toInt() and 0xFF

        val averaged = ByteArray(width * height) { index ->
            val offset = index / width * 2 * rowStride + index % width * 2
            val sum = brightness(offset) + brightness(offset + 1) +
                brightness(offset + rowStride) + brightness(offset + rowStride + 1)
            (sum / 4).toByte()
        }
        return PlanarYUVLuminanceSource(averaged, width, height, 0, 0, width, height, false)
    }

    private fun stopCamera() {
        cameraProvider.unbindAll()
        finish()
    }
}
