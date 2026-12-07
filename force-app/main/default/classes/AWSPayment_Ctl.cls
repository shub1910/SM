public class AWSPayment_Ctl {
    public String command { get; set; }
    public String accessCode { get; set; }
    public String merchantIdentifier { get; set; }
    public String merchantReference { get; set; }
    public String amount { get; set; }
    public String currency1 { get; set; }
    public String language { get; set; }
    public String customerEmail { get; set; }
    public String signature { get; set; }
    public String response { get; set; }
    
    public String storedRecordId { get; private set; }
    public String EOI_Signature { get; private set; }
    public String MerchantRef { get; private set; }

    public String requestPayload { get; set; }  // Store request payload
    
    public AWSPayment_Ctl() {
        response = '';
        // command = 'AUTHORIZATION';
        // accessCode = '3bK61VyP5osH38aPNpdu';
        // merchantIdentifier = 'cbd4fa3d';
        command = Label.Payfort_command;
        accessCode = Label.Payfort_accessCode;
        merchantIdentifier = Label.Payfort_merchantIdentifier;
        merchantReference = 'REF' + System.currentTimeMillis();
        language = 'en';
        
        Map<String, String> params = ApexPages.currentPage().getParameters();
        try {
            String recordId = params.get('recordId');
            
            storedRecordId = recordId;
            
            if (recordId != null) {
                EOI__c record = [SELECT Deposit_Amount__c, Currency__c,Company_Email__c, Email_Address__c FROM EOI__c WHERE Id = :recordId LIMIT 1];
                amount = String.valueOf(record.Deposit_Amount__c).replaceAll('[^\\d]', '');
                currency1 = record.Currency__c;
              //  customerEmail = record.Email_Address__c;
                
                customerEmail = String.isNotBlank(record.Email_Address__c) ? record.Email_Address__c : record.Company_Email__c;
                
                // Generate the signature
                String shaPhrase = 'P@ssw0rd';
                List<String> sortedKeys = new List<String>{
                    'access_code', 'amount', 'command', 'currency', 'customer_email', 'language', 
                        'merchant_identifier', 'merchant_reference'
                        };
                            sortedKeys.sort();
                
                String signatureString = shaPhrase;
                for (String key : sortedKeys) {
                    signatureString += key + '=' + (
                        key == 'access_code' ? accessCode :
                        key == 'amount' ? amount :
                        key == 'command' ? command :
                        key == 'currency' ? currency1 :
                        key == 'customer_email' ? customerEmail :
                        key == 'language' ? language :
                        key == 'merchant_identifier' ? merchantIdentifier :
                        key == 'merchant_reference' ? merchantReference : ''
                    );
                }
                signatureString += shaPhrase;
                
                signature = EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256', Blob.valueOf(signatureString)));
                EOI_Signature = signature;
                // Send HTTP Request
                HttpRequest request = new HttpRequest();
                request.setEndpoint('https://sbcheckout.payfort.com/FortAPI/paymentPage');
                request.setMethod('POST');
                request.setHeader('Content-Type', 'application/json');
                // request.setBody(JSON.serialize(new Map<String, Object>{
                //     'access_code' => accessCode,
                //         'amount' => amount,
                //         'command' => command,
                //         'currency' => currency1,
                //         'customer_email' => customerEmail,
                //         'language' => language,
                //         'merchant_identifier' => merchantIdentifier,
                //         'merchant_reference' => merchantReference,
                //         'signature' => signature
                //         }));

                String requestBody = JSON.serialize(new Map<String, Object>{
                    'access_code' => accessCode,
                        'amount' => amount,
                        'command' => command,
                        'currency' => currency1,
                        'customer_email' => customerEmail,
                        'language' => language,
                        'merchant_identifier' => merchantIdentifier,
                        'merchant_reference' => merchantReference,
                        'signature' => signature
                        });

                System.debug('Request Method: ' + requestBody);
                System.debug('Request Body: ' + requestBody);

                requestPayload = requestBody;
                System.debug('Request Payload: ' + requestPayload);
                request.setBody(requestBody);
                
                Http http = new Http();
                HttpResponse httpResponse = http.send(request);
                response = httpResponse.getBody();
                if (httpResponse.getStatusCode() == 302) {
                    String redirectUrl = httpResponse.getHeader('location');
                    System.debug('Redirect URL: ' + redirectUrl);
                }
                
                System.debug('HTTP Response: ' + response);
                System.debug('HTTP Status Code: ' + httpResponse.getStatus());
                System.debug('HTTP Response: ' + httpResponse.toString());
                System.debug('Response Body: ' + httpResponse.getBody());
                
            } else {
                //    logResponse('No recordId found in the URL. Parameters: ' + JSON.serialize(params));
                response = 'Response ' + JSON.serialize(params);
                System.debug('Response ' + response);
            }
        } catch (Exception e) {
            //   logResponse('Error: ' + e.getMessage() + '. Parameters: ' + JSON.serialize(params));
            response = 'Error: ' + e.getMessage() + '. Parameters: ' + JSON.serialize(params);
        }
    }
    
    public PageReference updatePaymentStatus() {
        try {
            if (storedRecordId != null) {
                EOI__c record = [SELECT Id FROM EOI__c WHERE Id = :storedRecordId LIMIT 1];
                record.EOI_Merchant_Reference__c = merchantReference;
                record.Payfort_Payload__c = requestPayload;
                record.isEOIPayment__c = true;
                System.debug('EOI Merchant 1 ' +  record);
                update record;
                System.debug('EOI Record updated successfully for Id: ' + storedRecordId);
            }
        } catch (Exception e) {
            System.debug('Error in while updating ' + e.getMessage());
        }
        return NULL;
    }
    
    
    public void logResponseManually() {
        if (String.isNotBlank(response)) {
            try {
                System.debug('Raw Response Content: ' + response);
                System.debug('Response Length: ' + response.length());
                
                if (response.startsWith('{') && response.endsWith('}')) {
                    // Try parsing the JSON
                    Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response);
                    String responseMerchantReference = (String) responseMap.get('merchant_reference');
                  //  MerchantRef = responseMerchantReference;
                    System.debug('Parsed Merchant Reference: ' + responseMerchantReference);
                } else {
                    System.debug('Response is not valid JSON. Attempting fallback parsing.');
                    
                    // Fallback parsing for partial response
                    if (response.contains('"merchant_reference"')) {
                        String merchantReference1 = response.substringAfter('"merchant_reference":"').substringBefore('"');
                        MerchantRef = merchantReference1;
                        System.debug('Extracted Merchant Reference: ' + merchantReference1);
                    } else {
                        System.debug('Merchant Reference not found in response.');
                    }
                }
                                
                if (response.contains('"response_message"')) {
                    String Response_Message_Res = response.substringAfter('"response_message":"').substringBefore('"');
                    System.debug('Extracted response_message: ' + Response_Message_Res);
                    if (Response_Message_Res != null) {
                        Exception__c exceptionLog = new Exception__c();
                        exceptionLog.Success_Fail__c = Response_Message_Res;
                        exceptionLog.Message__c = Response_Message_Res;
                        exceptionLog.Output__c = response;
                        exceptionLog.EOI_Merchant_Reference__c = MerchantRef;
                        exceptionLog.Invoice_Merchant_Reference__c = MerchantRef;
                        exceptionLog.Class_Name__c = 'AWSPayment_Ctl';
                        exceptionLog.Method_Name__c = 'logResponseManually';
                        insert exceptionLog;
                        System.debug('Exception record inserted successfully: ' + exceptionLog);
                    } else {
                        System.debug('response_message not found in response.');
                    }
                }
            } catch (Exception ex) {
                System.debug('Error logging Exception__c: ' + ex.getMessage());
            }
        } else {
            System.debug('No response to log!');
        }
    }
    
}