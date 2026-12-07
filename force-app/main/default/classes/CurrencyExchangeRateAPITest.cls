@isTest
public class CurrencyExchangeRateAPITest {
	@isTest
    public static void testSyncCurrencyExchangeRateSuccess() {
        String requestBody = '[{"SFID":"","FromCurrency": "INR","ToCurrency":"AED","Rate":"2.5","RateDate":"2024-01-01","RateType":"Samana Corporate"}]';
        
        Test.startTest();
        
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        CurrencyExchangeRateAPI.syncCurrencyExchangeRate();
        
        Test.stopTest();
        
        //System.assertEquals('application/json', res.headers.get('Content-Type'));
     //   System.assert(res.responseBody.toString().contains('Receipt Method Successfully Created'));
    }

	@isTest
    public static void testSyncCurrencyExchangeRateError() {
        String requestBody = '[{"SFID":"","FromCurrency": "INR","ToCurrency":"AED","Rate":"2.5","RateDate":"","RateType":"Samana Corporate"}]';
        
        Test.startTest();
        
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        CurrencyExchangeRateAPI.syncCurrencyExchangeRate();
        
        Test.stopTest();
        
        //System.assertEquals('application/json', res.headers.get('Content-Type'));
     //   System.assert(res.responseBody.toString().contains('Receipt Method Successfully Created'));
    }

	@isTest
    public static void testSyncCurrencyExchangeRateBlank() {
        String requestBody = '';
        
        Test.startTest();
        
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        CurrencyExchangeRateAPI.syncCurrencyExchangeRate();
        
        Test.stopTest();
        
        //System.assertEquals('application/json', res.headers.get('Content-Type'));
     //   System.assert(res.responseBody.toString().contains('Receipt Method Successfully Created'));
    }
}