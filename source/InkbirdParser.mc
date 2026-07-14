using Toybox.Lang as Lang;

module InkbirdParser {
    // Returnează un Array [Float, Float] sau null
    function parsePayload(bytes) {
        if (bytes == null || !(bytes instanceof Lang.ByteArray)) { return null; }
        
        var byteArray = bytes as Lang.ByteArray;
        if (byteArray.size() < 4) { return null; }

        try {
            // 1. TEMPERATURA: offset 0, SINT16 Little Endian
            var rawTempLE = byteArray.decodeNumber(
                Lang.NUMBER_FORMAT_SINT16, 
                {:offset => 0, :endianness => Lang.ENDIAN_LITTLE}
            ) as Lang.Number;
            var temp = rawTempLE.toFloat() / 100.0;

            // 2. UMIDITATEA: offset 2, UINT16 Little Endian (Adăugat conform Python)
            var rawHumLE = byteArray.decodeNumber(
                Lang.NUMBER_FORMAT_UINT16, 
                {:offset => 2, :endianness => Lang.ENDIAN_LITTLE}
            ) as Lang.Number;
            var humidity = rawHumLE.toFloat() / 100.0;

            return [temp, humidity];    
        } catch (e) {
            // Protecție out of bounds
        }
        return null;
    }
}
