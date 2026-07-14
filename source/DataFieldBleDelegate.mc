using Toybox.BluetoothLowEnergy as Ble;
using Toybox.Lang as Lang;

class DataFieldBleDelegate extends Ble.BleDelegate {
    private var _outputCallback;
    private const TARGET_MAC = "49:25:09:15:00:E9";
    
    private var SERVICE_UUID = Ble.stringToUuid("0000fff0-0000-1000-8000-00805f9b34fb");
    private var CHAR_UUID    = Ble.stringToUuid("0000fff2-0000-1000-8000-00805f9b34fb");
    
    private var _activeDevice as Ble.Device? = null;

    function initialize(callback) {
        BleDelegate.initialize();
        _outputCallback = callback;
    }

    function onScanResults(scanResults as Ble.Iterator) as Void {
        for (var res = scanResults.next(); res != null; res = scanResults.next()) {
            if (res instanceof Ble.ScanResult) {
                var scanResult = res as Ble.ScanResult;
                if (scanResult.hasAddress(TARGET_MAC)) {
                    Ble.setScanState(Ble.SCAN_STATE_OFF); 
                    _activeDevice = Ble.pairDevice(scanResult); 
                    return;
                }
            }
        }
    }

    function onConnectedStateChanged(device as Ble.Device, state as Ble.ConnectionState) as Void {
        if (state == Ble.CONNECTION_STATE_CONNECTED) {
            _activeDevice = device;
            var service = device.getService(SERVICE_UUID) as Ble.Service?;
            if (service != null) {
                var characteristic = service.getCharacteristic(CHAR_UUID) as Ble.Characteristic?;
                if (characteristic != null) {
                    characteristic.requestRead();
                }
            }
        } else if (state == Ble.CONNECTION_STATE_DISCONNECTED) {
            _activeDevice = null;
        }
    }

    function onCharacteristicRead(
        characteristic as Ble.Characteristic, 
        status as Ble.Status, 
        value as Lang.ByteArray
    ) as Void {
        if (status == Ble.STATUS_SUCCESS && value != null) {
            var parsedData = InkbirdParser.parsePayload(value); // Returnează [temp, hum]
            if (parsedData != null) {
                _outputCallback.invoke(parsedData);
            }
        }
        disconnectCurrentDevice();
    }

    function disconnectCurrentDevice() as Void {
        if (_activeDevice != null) {
            Ble.unpairDevice(_activeDevice as Ble.Device);
            _activeDevice = null;
        }
    }
}
