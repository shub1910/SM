public class GenerateFGRNOCController {
    
    public GenerateFGRNOCController() {
        
    }
   
    @AuraEnabled(cacheable=true)
   public static String getCustomerUnitsAndGenerateFGRNOC(String salesBookingId) {
        System.debug('salesBookingId ::::: ' + salesBookingId);
        String result = 'error';

        try {
            List<Fixed_Guaranteed_Returns__c> fgrList = [
                SELECT Id, Customer_Unit__c, Sales_Booking__r.Project__r.Project_Code__c
                FROM Fixed_Guaranteed_Returns__c
                WHERE Sales_Booking__c = :salesBookingId
            ];

            if (!fgrList.isEmpty()) {
                String projectCode = fgrList[0].Sales_Booking__r.Project__r.Project_Code__c;

                Set<Id> fgrId = new Set<Id>();
                for (Fixed_Guaranteed_Returns__c fgr : fgrList) {
                   fgrId.add(fgr.Id);
                }

                if (!fgrId.isEmpty()) {
                    CreateDrawloopDoc.createDoc(fgrId, projectCode, null, null, 'FGRNOC');
                    result = 'success';
                } else {
                    System.debug('No valid Customer Units found for FGR records');
                }
            } else {
                System.debug('No FGR records found for Sales Booking ID: ' + salesBookingId);
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }

        return result;
    }
}