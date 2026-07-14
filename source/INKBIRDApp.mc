using Toybox.Application as App;

class INKBIRDApp extends App.AppBase {
    private var _dataFieldInstance;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {}

    function getInitialView() {
        _dataFieldInstance = new InkbirdDataField();
        return [ _dataFieldInstance ];
    }

    function onStop(state) {}
    
    // Eliminat getServiceDelegate() - nu mai avem proces separat de fundal
}
