/**
* @Name : PlatformEventHandler
* @Description : Handler class for CTI_Notification__e platform events. Processes incoming CTI requests 
*                from Genesys system to generate and email SOA or Receipt PDFs.
*                Parses request payload, and queues appropriate processing jobs.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Feb 11, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Jan 29, 2026 | Prajwal Tijare  | Initial Version
**/
public Without Sharing class PlatformEventHandler {
    
    public static void handleEvents(List<CTI_Notification__e> events) {
        
        for(CTI_Notification__e event : events) {
            if (event.Source__c != 'Genesys') {
                continue;
            }
            
            Map<String, Object> payloadMap = parsePayload(event.Request_Payload__c);
            if (payloadMap == null || !payloadMap.containsKey('unitId')) {
                continue;
            }
            String unitId = (String) payloadMap.get('unitId');
            
            if (event.Purpose_of_Request__c == 'sendSOA') {
                System.enqueueJob(new CTI_ProcessSOAQueueable(unitId));
            } 
            else if (event.Purpose_of_Request__c == 'sendReceipt') {
                System.enqueueJob(new CTI_ProcessReceiptQueueable(unitId));
            }
        }
    }
    
    @TestVisible
    private static Map<String, Object> parsePayload(String payloadJson) {
        try {
            if (String.isBlank(payloadJson)) {
                return null;
            }
            return (Map<String, Object>) JSON.deserializeUntyped(payloadJson);
        } catch (Exception e) {
            return null;
        }
    }
}