({
    doInit: function () {
        var styleId = 'task-update-action-modal-style';
        if (document.getElementById(styleId)) {
            return;
        }

        var style = document.createElement('style');
        style.id = styleId;
        style.type = 'text/css';
        style.appendChild(document.createTextNode(
            '.slds-modal__container {' +
                'width: 640px !important;' +
                'max-width: 92vw !important;' +
            '}' +
            '.slds-modal__content {' +
                'height: auto !important;' +
                'max-height: 82vh !important;' +
                'overflow: visible !important;' +
            '}'
        ));
        document.head.appendChild(style);
    },

    handleClose: function () {
        $A.get('e.force:closeQuickAction').fire();
    }
})
