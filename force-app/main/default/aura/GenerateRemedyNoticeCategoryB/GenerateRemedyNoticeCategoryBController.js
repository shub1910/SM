({
    doInit : function(component, event, helper) {
        helper.showSpinner(component); 
        
        console.log('>>state>>'+component.get("v.recordId"));
        
        var generateVfPageName = component.get("c.getVfPageName");
        generateVfPageName.setParams({
            recordId: component.get("v.recordId")
        });        
        generateVfPageName.setCallback(this, function(response) {
            var state = response.getState();
            console.log('>>state>>'+state);
            if (state === "SUCCESS") {
                var pageName = response.getReturnValue();
                console.log('>>pageName>>>'+pageName);  
                var pdfURl = '/apex/'+pageName+'?id='+component.get("v.recordId");
                component.set('v.pdfURL', pdfURl);
            }
        });
        $A.enqueueAction(generateVfPageName);        
        
        // Dummy Spinner in place
        setTimeout(function () {
            helper.hideSpinner(component);
        }, 3000);
    },
    
    generateDocumentJS : function(component, event, helper) {
        var generateDocumentAction = component.get("c.generateDocument");
        helper.showSpinner(component);
        generateDocumentAction.setParams({
            recordId: component.get("v.recordId")
        });
        generateDocumentAction.setCallback(this, function(response) {
            component.set('v.disableButton', true );
            var state = response.getState();
            if (state === "SUCCESS") {
                var response = response.getReturnValue();
                if (response == true) {
                    //helper.showSuccess(component, event, 'Sales Offer created successfully!!');
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        title : 'Success',
                        message: 'Document created successfully!!',
                        duration:' 5000',
                        key: 'info_alt',
                        type: 'success',
                        mode: 'dismissible'
                    });
                    toastEvent.fire();
                    $A.get("e.force:closeQuickAction").fire();
                    // Refresh the page after modal closes
                    setTimeout(function(){
                        window.location.reload();   // FULL PAGE REFRESH
                    }, 500);
                } else {
                    component.set('v.disableButton', false );
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        title : 'Error',
                        message: 'Something went wrong, please contact admin!',
                        duration:' 5000',
                        key: 'info_alt',
                        type: 'error',
                        mode: 'dismissible'
                    });
                    toastEvent.fire();
                }    
            }
              helper.hideSpinner(component);
        });
      
        $A.enqueueAction(generateDocumentAction);
    },
    
    cancel : function(component, event, helper) {
        $A.get("e.force:closeQuickAction").fire();	
    },
    
    gotoURL : function (component, event, helper) {
        window.open(component.get("v.pdfURL"), '_blank');
    },
    
})