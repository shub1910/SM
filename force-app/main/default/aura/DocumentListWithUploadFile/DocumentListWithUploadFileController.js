({
    doInit: function(component, event, helper) {
        var action = component.get("c.getData");
         action.setParams({
            parentId: component.get("v.recordId")
        });
        
        action.setCallback(this, function (response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                console.log(response.getReturnValue());
                component.set("v.data", response.getReturnValue());
				component.set("v.countofData", response.getReturnValue().length);                
                // Handle success
            } else {
                console.error(response.getError());
                // Handle error
            }
        });

        $A.enqueueAction(action);
    },
    /*handleUploadFinished: function (component, event, helper) {
        var uploadedFiles = event.getParam("files");
        var recordId = event.getSource().get("v.recordId");
        var fileName = uploadedFiles[0].name;
        var base64Data = '';
        var toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "title": "Success!",
            "message": "File uploaded successfully!.",
            "type": "success"
        });
        toastEvent.fire();
        //var reader = new FileReader();
        //reader.onloadend = function () {
          //  base64Data = reader.result.split(',')[1];
            //helper.uploadFile(component, recordId, fileName, base64Data);
            //var toastEvent = $A.get("e.force:showToast");
            //toastEvent.setParams({
             //   "title": "Success!",
              //  "message": "File uploaded successfully!."
            //});
            //toastEvent.fire();
        //};
        //reader.readAsDataURL(uploadedFiles[0]);
    }*/
})