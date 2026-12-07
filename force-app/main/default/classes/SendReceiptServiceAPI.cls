/**
* @File Name : SendReceiptServiceAPI.cls
* @Description : Class to send Receipt details for download to Anacity
* @Author : Rajiv Kumar Bhatter
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* v1.1 |  23-02-2026 |  PB | Updated the API's for Boomi purpose to handle the POST request for Preview/Download SOA 
                                and GetReciept, as the current API's Anacity API's should not be impacted, hence added POST methods
                                to existing service classes
**/ 

@RestResource(urlMapping='/samanaSFDC/SendReceipt/*')
global with sharing class SendReceiptServiceAPI {
    
    public static Blob getAESKey() {
        Integration_Config__mdt cfg =
            Integration_Config__mdt.getInstance('Default');
        
        if (cfg == null || String.isBlank(cfg.AES_Key__c)) {
            throw new AuraHandledException('AES Key configuration missing');
        }
        return EncodingUtil.base64Decode(cfg.AES_Key__c);
    }
    
    public static Map<String, String> encryptHTML(Blob htmlBlob) {
        
        if (htmlBlob == null) {
            throw new AuraHandledException('HTML content is empty');
        }
        
        Blob aesKey = getAESKey();
        Blob iv = EncodingUtil.base64Decode('blImWN71K8mnPAkaSoQkM7');
        
        if (iv == null || iv.size() != 16) {
            throw new AuraHandledException('Invalid AES IV');
        }
        
        Blob encryptedBlob =
            Crypto.encrypt('AES256', aesKey, iv, htmlBlob);
        
        return new Map<String, String>{
            'encryptedData' => EncodingUtil.base64Encode(encryptedBlob),
                'iv'            => EncodingUtil.base64Encode(iv)
                };
                    }
    
    public static String safeBlobToString(Blob blobValue) {
        if (blobValue == null) return null;
        
        try {
            return blobValue.toString();
        } catch (Exception ex) {
            return EncodingUtil.base64Encode(blobValue);
        }
    }
    
    //v1.1
    @HttpPost
    global static void handlePostRequest() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        handleRequest(req); 
    }

    
   @HttpGet
    global static void sendReceipt() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        handleRequest(req); //v1.1
    }

    public static void handleRequest(RestRequest req){
        RestResponse res = RestContext.response;
        try {
            
            if (req.requestBody == null) {
                returnError(400, 'Request body is missing');
                return;
            }
            Map<String, Object> bodyMap;
            try {
                bodyMap = (Map<String, Object>)
                    JSON.deserializeUntyped(req.requestBody.toString());
            } catch (Exception e) {
                returnError(400, 'Invalid JSON format');
                return;
            }
            
            String recordId = (String) bodyMap.get('receiptid');
            if (String.isBlank(recordId)) {
                returnError(400, 'Missing receiptId');
                return;
            }
            
            
            List<Receipt__c> receipts = [
                SELECT Id,Name
                FROM Receipt__c
                WHERE Id = :recordId
            ];
            
            if (receipts.isEmpty()) {
                returnError(404, 'Receipt not found');
                return;
            }
            
            Receipt__c receipt = receipts[0];
            
            PageReference pageRef = Page.PrintReceiptHTML;
            pageRef.getParameters().put('id', receipt.Id);
            
            Blob htmlBlob;
            
            if (Test.isRunningTest()) {
                htmlBlob = Blob.valueOf('<html><body>TEST RECEIPT</body></html>');
            } else {
                try {
                    htmlBlob = pageRef.getContent();
                } catch (Exception ex) {
                    returnError(500, 'Unable to generate receipt HTML');
                    return;
                }
            }
            
            String htmlString = safeBlobToString(htmlBlob);
            if (String.isBlank(htmlString)) {
                returnError(500, 'Generated HTML is empty');
                return;
            }
            
            Map<String, String> encrypted = encryptHTML(htmlBlob);
            /* ---------- Response ---------- */
            Map<String, Object> responseBody = new Map<String, Object>{
                'filename'   => 'Receipt_' + receipt.Name + '.pdf',
                    'format'     => 'pdf',
                  //  'html'       => htmlString,
                     'encryptedData' => encrypted.get('encryptedData'),
                     'iv'            => encrypted.get('iv'),
                    'status'     => 'SUCCESS',
                    'httpStatus' => 200
                    };
                        
                        res.statusCode = 200;
            res.addHeader('Content-Type', 'application/json');
            res.responseBody =
                Blob.valueOf(JSON.serialize(responseBody));
           //   res.responseBody = Blob.valueOf(htmlString);
            
        } catch (Exception e) {
            returnError(500, e.getMessage());
        }
    }
    
    
    private static void returnError(Integer code, String errorMsg) {
        
        RestResponse res = RestContext.response;
        res.statusCode = code;
        res.addHeader('Content-Type', 'application/json');
        
        Map<String, Object> err = new Map<String, Object>{
            'status'     => 'ERROR',
                'message'    => errorMsg,
                'httpStatus' => code
                };
                    
                    res.responseBody = Blob.valueOf(JSON.serialize(err));
    }
}