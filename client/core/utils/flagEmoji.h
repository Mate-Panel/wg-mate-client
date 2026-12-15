#ifndef FLAGEMOJI_H
#define FLAGEMOJI_H

#include <QString>

namespace flagEmoji
{
    inline bool isRegionalIndicator(char32_t symbol)
    {
        return symbol >= 0x1F1E6 && symbol <= 0x1F1FF;
    }

    inline QString countryCode(const QString &text)
    {
        const QList<uint> symbols = text.toUcs4();
        for (int i = 0; i + 1 < symbols.size(); ++i) {
            if (isRegionalIndicator(symbols.at(i)) && isRegionalIndicator(symbols.at(i + 1))) {
                return QString(QChar(u'A' + symbols.at(i) - 0x1F1E6)) + QChar(u'A' + symbols.at(i + 1) - 0x1F1E6);
            }
        }
        return {};
    }

    inline QString plainLetters(const QString &text)
    {
        QString result;
        for (const uint symbol : text.normalized(QString::NormalizationForm_KC).toUcs4()) {
            if (symbol >= 0x1F150 && symbol <= 0x1F169) {
                result.append(QChar(u'A' + symbol - 0x1F150));
            } else if (symbol >= 0x1F170 && symbol <= 0x1F189) {
                result.append(QChar(u'A' + symbol - 0x1F170));
            } else {
                result.append(QChar::fromUcs4(symbol));
            }
        }
        return result;
    }

    inline QString withoutFlags(const QString &text)
    {
        QString result;
        for (const uint symbol : plainLetters(text).toUcs4()) {
            const QChar::Category category = QChar::category(symbol);
            if (!isRegionalIndicator(symbol) && category != QChar::Other_Format && symbol != 0xFE0F) {
                result.append(QChar::fromUcs4(symbol));
            } else if (symbol == 0x200C) {
                result.append(QChar(0x200C));
            }
        }
        return result.simplified();
    }
}

#endif // FLAGEMOJI_H
