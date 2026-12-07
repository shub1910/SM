@RestResource(urlMapping='/getCustomer/*')
global class CRM_GET_CUSTOMER {
    
    @HttpGet
    global static void doGet() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        
        String unitName = req.params.get('unitName');
        System.debug('unitName: ' + unitName);
        
        if (String.isEmpty(unitName)) {
            res.statusCode = 400; // Bad Request
            res.responseBody = Blob.valueOf('Error: Please try with correct unit name.');
            return;
        }
        
        try {
            List<Customer_Unit__c> lstCU = [
                SELECT Id, Account__c, Account__r.Name
                FROM Customer_Unit__c
                WHERE Name = :unitName AND Unit_Active__c = 'Yes'
                LIMIT 1
            ];
            
            if (lstCU.isEmpty()) {
                res.statusCode = 404; // Not Found
                res.responseBody = Blob.valueOf('Error: No active customer unit found with the provided unit name.');
                return;
            }
            
            Customer_Unit__c customerUnit = lstCU[0];
            String accountName = customerUnit.Account__r.Name;
            
            Map<String, Object> responseMap = new Map<String, Object>{
                'accountName' => accountName
            };
            
            res.statusCode = 200; // OK
            res.responseBody = Blob.valueOf(JSON.serialize(responseMap));
            
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage());
            res.statusCode = 500; // Internal Server Error
            res.responseBody = Blob.valueOf('Error: An unexpected error occurred. ' + e.getMessage());
        }
    }
}