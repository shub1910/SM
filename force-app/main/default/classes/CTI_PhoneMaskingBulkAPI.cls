/**
* @Name : CTI_PhoneMaskingBulkAPI
* @Description : Bulk API that sends multiple phone numbers to Boomi in a single request 
*                and receives corresponding secure tokens for and click-to-dial functionality.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Feb 12, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Feb 6, 2026 | Prajwal Tijare  | Initial Version
**/
public Without sharing class CTI_PhoneMaskingBulkAPI {
    
    public class PhoneNumberWrapper {
        public String PhoneNumber;
    }
    
    public class ResponseRecord {
        public String PhoneNumber;
        public String TokenNumber;
    }
    
    public class BulkApiResponse {
        public List<ResponseRecord> records;
    }
    
    public static Map<String, String> getMaskedNumbers(List<String> phoneNumbers) {
        Map<String, String> phoneToTokenMap = new Map<String, String>();
        
        if (phoneNumbers == null || phoneNumbers.isEmpty()) {
            return phoneToTokenMap;
        }
        
        try {
            List<PhoneNumberWrapper> requestList = new List<PhoneNumberWrapper>();
            for (String phone : phoneNumbers) {
                if (String.isNotBlank(phone)) {
                    PhoneNumberWrapper wrapper = new PhoneNumberWrapper();
                    wrapper.PhoneNumber = phone;
                    requestList.add(wrapper);
                }
            }
            
            if (requestList.isEmpty()) {
                return phoneToTokenMap;
            }
            
            String requestBody = JSON.serialize(requestList);
            System.debug('Request Body: ' + requestBody);
            
            String namedCredential = runningInASandbox ? 'Boomi_SB' : 'Boomi_Prod';
            system.debug('namedCredential '+namedCredential);
            
            HttpRequest request = new HttpRequest();
            
            request.setEndpoint('callout:' + namedCredential + '/ws/rest/GenesysAPI/bulkEncoding');
            request.setMethod('POST');
            request.setHeader('Content-Type', 'application/json');
            request.setHeader('Accept', 'application/json');
            request.setTimeout(30000);
            request.setBody(requestBody);
            
            HttpResponse response = new Http().send(request);
            
            if (response.getStatusCode() == 200) {
                String responseBody = response.getBody();
                System.debug('Response Body: ' + responseBody);
                
                try {
                    BulkApiResponse bulkResponse = (BulkApiResponse) JSON.deserialize(
                        responseBody,
                        BulkApiResponse.class
                    );
                    
                    if (bulkResponse != null && bulkResponse.records != null) {
                        for (ResponseRecord resp : bulkResponse.records) {
                            if (String.isNotBlank(resp.PhoneNumber) && String.isNotBlank(resp.TokenNumber)) {
                                phoneToTokenMap.put(
                                    resp.PhoneNumber,
                                    resp.TokenNumber
                                );
                            }
                        }
                    }
                } catch (Exception jsonEx) {
                    System.debug('Direct list deserialization attempt: ' + jsonEx.getMessage());
                    
                }
                if (!phoneToTokenMap.isEmpty()) {
                    return phoneToTokenMap;
                }
                
            } else {
                System.debug('Bulk API call failed with status: ' + response.getStatusCode());
                System.debug('Response Body: ' + response.getBody());
            }
            
        } catch (Exception e) {
            System.debug('Exception in getMaskedNumbers: ' + e.getMessage() + ' at line ' + e.getLineNumber());
            System.debug('Stack trace: ' + e.getStackTraceString());
        }
        return phoneToTokenMap;
    }
    
    public static Boolean runningInASandbox {
        get {
            if (runningInASandbox == null) {
                runningInASandbox = [SELECT IsSandbox FROM Organization LIMIT 1].IsSandbox;
            }
            return runningInASandbox;
        }
        set;
    }
}