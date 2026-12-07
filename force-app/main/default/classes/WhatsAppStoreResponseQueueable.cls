public class WhatsAppStoreResponseQueueable implements Queueable {
    private String responseJson;
    private Id recId;

    // Constructor to pass data
    public WhatsAppStoreResponseQueueable(String responseJson, Id recId) {
        this.responseJson = responseJson;
        this.recId = recId;
    }

    // Execute method for Queueable
    public void execute(QueueableContext context) {
        try {
            WhatsappResponseWrapper response = (WhatsappResponseWrapper) JSON.deserialize(responseJson, WhatsappResponseWrapper.class);

            if (response != null) {
                WhatsApp_Message__c wmRecord = new WhatsApp_Message__c();
                wmRecord.MID__c = response.mid;
                wmRecord.Status_Code__c = response.statusCode;
                wmRecord.Description__c = response.statusDesc;
                wmRecord.Lead__c = recId; // Associate with the Lead

                insert wmRecord;

                System.debug('WhatsApp_Message__c record created successfully: ' + wmRecord);
            } else {
                System.debug('Response is null. No record will be created.');
            }
        } catch (Exception e) {
            System.debug('Error while storing response: ' + e.getMessage());
        }
    }

    public class WhatsappResponseWrapper {
        // Define variables to match the JSON fields
        public String statusCode;
        public String statusDesc;
        public String mid;
    }
}