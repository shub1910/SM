({
    invoke: function (component) {
        var recordId = component.get('v.recordId');
        if (!recordId || !/^[a-zA-Z0-9]{15}([a-zA-Z0-9]{3})?$/.test(recordId)) {
            throw new Error('A valid Receipt record ID is required to refresh the page.');
        }

        // Load the clean record URL so the quick action is not reopened on reload.
        window.location.replace('/lightning/r/Receipt__c/' + recordId + '/view');
    }
})
