/**
* @Description : Class to Generate SOA as HTML and send to Anacity (GET + JSON body - same style as SendReceiptServiceAPI)
* @Author : Rajiv Bhatter
* @Last Modified By : Rajiv Bhatter
* @Last Modified On : December 12, 2025
* @* Modified by suresh | December 12, 2025 |
**/

@RestResource(urlMapping='/samanaSFDC/GenerateSOA/*')
global with sharing class SOAGenerationAnacity {
    
    /* ------------ AES (FUTURE USE) --------- */
    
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
    
    /* ---------- UTILS ----------- */
    
    public static String safeBlobToString(Blob blobValue) {
        if (blobValue == null) return null;
        
        try {
            return blobValue.toString();
        } catch (Exception ex) {
            return EncodingUtil.base64Encode(blobValue);
        }
    }
    /* ---------- REST API ----------- */
    
    @HttpPost
    global static void handleGetRequests() {
        
        RestRequest req = RestContext.request;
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
            } catch (Exception ex) {
                returnError(400, 'Invalid JSON body');
                return;
            }
            
            String recordId = (String) bodyMap.get('customerunitid');

            if (String.isBlank(recordId)) {
                returnError(400, 'Missing customerunitid');
                return;
            }
            
            
            
            /* ---------- Customer Unit ---------- */
            List<Customer_Unit__c> unitList = [
                SELECT Id
                FROM Customer_Unit__c
                WHERE Id = :recordId
                LIMIT 1
            ];
            
            if (unitList.isEmpty()) {
                returnError(404, 'Customer Unit not found');
                return;
            }
            
            /* ---------- Render VF ---------- */
            PageReference pageRef = Page.GenerateSOAAnacity;
            pageRef.getParameters().put('id', unitList[0].Id);
            
            Blob rendered;
            
            if (Test.isRunningTest()) {
                rendered = Blob.valueOf('<html><body>TEST SOA</body></html>');
            } else {
                try {
                    rendered = pageRef.getContent();
                } catch (Exception ex) {
                    returnError(500, 'Unable to generate SOA HTML');
                    return;
                }
            }
            
            String html = safeBlobToString(rendered);
            if (String.isBlank(html)) {
                returnError(500, 'Generated HTML is empty');
                return;
            }
               Map<String, String> encrypted = encryptHTML(Blob.valueOf(html));            
            /* ---------- Response ---------- */
            Map<String, Object> result = new Map<String, Object>{
                'filename'   => 'SOA_' + recordId + '.html',
                    'format'     => 'html',
                    'html'       => html,
                    'encryptedData' => encrypted.get('encryptedData'),
                      'iv'            => encrypted.get('iv'),
                    'status'     => 'SUCCESS',
                    'httpStatus' => 200
                    };
                        
                        res.statusCode = 200;
            res.addHeader('Content-Type', 'application/json');
            res.responseBody =  Blob.valueOf(JSON.serialize(result));
         //     res.responseBody = Blob.valueOf(html);
        } catch (Exception e) {
            returnError(500, e.getMessage());
        }
    }
    
    /* ---------- ERROR HANDLER ---------- */
    
    private static void returnError(Integer code, String msg) {
        
        RestResponse res = RestContext.response;
        res.statusCode = code;
        res.addHeader('Content-Type', 'application/json');
        
        Map<String, Object> err = new Map<String, Object>{
            'status'     => 'ERROR',
                'message'    => msg,
                'httpStatus' => code
                };
                    
                    res.responseBody = Blob.valueOf(JSON.serialize(err));
    }
}