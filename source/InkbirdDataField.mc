using Toybox.WatchUi as Ui;
using Toybox.BluetoothLowEnergy as Ble;
using Toybox.Graphics as Gfx;
using Toybox.FitContributor as Fit;

class InkbirdDataField extends Ui.DataField {
    private var _tempValue as Toybox.Lang.Float? = null;
    private var _humValue as Toybox.Lang.Float? = null;
    
    private var _bleDelegate as DataFieldBleDelegate? = null;
    private var _isScanningOrConnected as Toybox.Lang.Boolean = false;
    private var _bleInitialized as Toybox.Lang.Boolean = false;
    private var _secondsCounter as Toybox.Lang.Number = 0;
    
    // Câmpurile FIT de scriere în activitate
    private var _fitTempField as Fit.Field? = null;
    private var _fitHumidityField as Fit.Field? = null;
    
    private const INKBIRD_TEMP_FIT_ID = 0;
    private const INKBIRD_HUM_FIT_ID = 1;

    function initialize() {
        DataField.initialize();
        
        // Înregistrăm câmpul de Temperatură (ID 0)
        try {
            _fitTempField = createField(
                "fit_label",
                INKBIRD_TEMP_FIT_ID,
                Fit.DATA_TYPE_FLOAT,
                {:mesgType => Fit.MESG_TYPE_RECORD, :units => "fit_units"}
            );
        } catch (e) {
            _fitTempField = null;
        }

        // Înregistrăm câmpul de Umiditate (ID 1)
        try {
            _fitHumidityField = createField(
                "fit_hum_label",
                INKBIRD_HUM_FIT_ID,
                Fit.DATA_TYPE_FLOAT,
                {:mesgType => Fit.MESG_TYPE_RECORD, :units => "fit_hum_units"}
            );
        } catch (e) {
            _fitHumidityField = null;
        }
    }

    function onLayout(dc) {
        return; 
    }

    private function safeInitializeBle() as Void {
        try {
            _bleDelegate = new DataFieldBleDelegate(method(:onDataReceived));
            Ble.setDelegate(_bleDelegate);
            
            var inkbirdProfile = {
                :uuid => Ble.stringToUuid("0000fff0-0000-1000-8000-00805f9b34fb"),
                :characteristics => [
                    {
                        :uuid => Ble.stringToUuid("0000fff2-0000-1000-8000-00805f9b34fb")
                    }
                ]
            };
            Ble.registerProfile(inkbirdProfile);
            
            triggerBlePollLoop();
            _bleInitialized = true;
        } catch (e) {
            _bleInitialized = false;
        }
    }

    // Callback-ul primește acum un Array: [temp, humidity]
    function onDataReceived(data as Toybox.Lang.Array) as Void {
        if (data instanceof Toybox.Lang.Array && data.size() >= 2) {
            _tempValue = data[0] as Toybox.Lang.Float;
            _humValue = data[1] as Toybox.Lang.Float;
            
            // Salvare în fișierul FIT pentru graficele de pe telefon
            if (_fitTempField != null && _tempValue != null) {
                _fitTempField.setData(_tempValue);
            }
            if (_fitHumidityField != null && _humValue != null) {
                _fitHumidityField.setData(_humValue);
            }
        }
        _isScanningOrConnected = false;
        Ui.requestUpdate();
    }

    function triggerBlePollLoop() as Void {
        try {
            if (_isScanningOrConnected) {
                Ble.setScanState(Ble.SCAN_STATE_OFF);
                if (_bleDelegate != null) {
                    _bleDelegate.disconnectCurrentDevice();
                }
            }
            _isScanningOrConnected = true;
            Ble.setScanState(Ble.SCAN_STATE_SCANNING);
        } catch (e) {
            _isScanningOrConnected = false;
        }
    }

    function compute(info) {
        if (!_bleInitialized) {
            safeInitializeBle();
        }

        _secondsCounter++;
        if (_secondsCounter >= 30) {
            _secondsCounter = 0;
            triggerBlePollLoop();
        }
        return null; 
    }

    // Randare pe două rânduri optimizată pentru ecranul monocrom Instinct 2
    function onUpdate(dc) {
        var bgColor = getBackgroundColor();
        dc.setColor(bgColor, Gfx.COLOR_TRANSPARENT);
        dc.clear();

        var fgColor = (bgColor == Gfx.COLOR_BLACK) ? Gfx.COLOR_WHITE : Gfx.COLOR_BLACK;
        dc.setColor(fgColor, Gfx.COLOR_TRANSPARENT);

        var width = dc.getWidth();
        var height = dc.getHeight();
        var centerX = width / 2;
        
        // Generare stringuri de afișat
        var tempString = "-- °C";
        var humString  = "-- %";

        if (_tempValue != null) {
            tempString = _tempValue.format("%.0f") + " °C";
        }
        if (_humValue != null) {
            humString = _humValue.format("%.0f") + " %";
        }

        var dataString = tempString + " | " + humString;

        // Desenăm cele două valori decalat pe verticală pentru lizibilitate maximă
        dc.drawText(centerX, (height / 2) - (dc.getFontHeight(Gfx.FONT_SMALL) / 2), Gfx.FONT_SMALL, dataString, Gfx.TEXT_JUSTIFY_CENTER);
    }

    function onHide() {
        try {
            Ble.setScanState(Ble.SCAN_STATE_OFF);
            if (_bleDelegate != null) {
                _bleDelegate.disconnectCurrentDevice();
            }
        } catch (e) { }
    }
}
