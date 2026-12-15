package org.amnezia.vpn

import android.app.Application
import androidx.datastore.core.CorruptionException
import androidx.datastore.core.MultiProcessDataStoreFactory
import androidx.datastore.core.Serializer
import androidx.datastore.core.handlers.ReplaceFileCorruptionHandler
import androidx.datastore.dataStoreFile
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.serialization.ExperimentalSerializationApi
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.decodeFromByteArray
import kotlinx.serialization.encodeToByteArray
import kotlinx.serialization.protobuf.ProtoBuf
import org.amnezia.vpn.util.Log

private const val TAG = "ToolsState"
private const val STORE_FILE_NAME = "toolsState"

@Serializable
data class ToolsState(val lanSharing: Boolean = false)

object ToolsStore {
    private lateinit var app: Application

    private val dataStore = MultiProcessDataStoreFactory.create(
        serializer = ToolsStateSerializer,
        produceFile = { app.dataStoreFile(STORE_FILE_NAME) },
        corruptionHandler = ReplaceFileCorruptionHandler { ToolsState() }
    )

    fun init(app: Application) {
        this.app = app
    }

    fun dataFlow(): Flow<ToolsState> = dataStore.data.catch { e ->
        Log.e(TAG, "Failed to read tools state: ${e.message}")
        emit(ToolsState())
    }

    suspend fun update(transform: (ToolsState) -> ToolsState) {
        try {
            dataStore.updateData(transform)
        } catch (e: IOException) {
            Log.e(TAG, "Failed to store tools state: $e")
        }
    }
}

@OptIn(ExperimentalSerializationApi::class)
private object ToolsStateSerializer : Serializer<ToolsState> {
    override val defaultValue = ToolsState()

    override suspend fun readFrom(input: InputStream): ToolsState = try {
        ProtoBuf.decodeFromByteArray(input.readBytes())
    } catch (e: SerializationException) {
        throw CorruptionException("Failed to deserialize tools state", e)
    }

    override suspend fun writeTo(t: ToolsState, output: OutputStream) = output.write(ProtoBuf.encodeToByteArray(t))
}
