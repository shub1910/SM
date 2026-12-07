public class SMSSender {
    
    @InvocableMethod (label = 'SMS Invocable' description = 'send record details to apex to make SMS Service')
    public static void callSMSService(List<String> jsonData) {
        Boolean byPassWhatsappIntVal =  System.Label.Bypass_Whatsapp_SMS_Integration == 'true' ? true : false;
        if(!byPassWhatsappIntVal){
            system.debug(jsonData);
            Map<String, Object> dataMap = (Map<String, Object>) JSON.deserializeUntyped(jsonData[0]);
            String countryCode = (String) dataMap.get('countryCode');
            String code = countryCode.substringAfter(': ').trim();
            String mobile = (String) dataMap.get('mobile');
            string recipient = code+mobile;
            String message = 'Dear Customer,\n' +
                'Welcome to Samana! We’re excited to have you with us and are committed to making your experience seamless and rewarding.\n\n' +
                'In the next 24 hours, you’ll receive a welcome call from our team to guide you through the onboarding process. ' +
                'This call will be conducted via video, so we kindly ask you to have the required documents ready:\n\n' +
                'Documents like proof of identity, address verification, etc.\n' +
                'We’re looking forward to connecting with you soon!';
            sendSMS(recipient, message);
        }
    }
    @Future(callout=true)
    public static void sendSMS(String dest, String text) {
        // URL encode the text parameter
        String encodedText = EncodingUtil.urlEncode(text, 'UTF-8');
        
        HttpRequest request = new HttpRequest();
        request.setEndpoint('https://japi.instaalerts.zone/httpapi/QueryStringReceiver?ver=1.0&key=PwFz3fY8DxmYPbKecq4wEA==&dest=' + dest + '&send=TANLA&text=' + encodedText);
        request.setMethod('POST');
        
        Http http = new Http();
        HttpResponse response = http.send(request);
        
        if (response.getStatusCode() == 200) {
            System.debug('API call successful!');
            System.debug(response.getBody());
        } else {
            System.debug('API call failed with status code: ' + response.getStatusCode());
            System.debug(response.getBody());
        }
    }
}