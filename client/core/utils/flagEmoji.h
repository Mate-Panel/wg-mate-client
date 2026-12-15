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

    inline QString withoutFlags(const QString &text)
    {
        QString result;
        for (const uint symbol : text.toUcs4()) {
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
