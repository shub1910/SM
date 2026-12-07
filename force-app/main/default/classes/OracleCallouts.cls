public class OracleCallouts {
    
    public static string CONTENT_TYPE_KEY = 'content-type';
    public static string CONTENT_TYPE_VALUE = 'application/json';
    public static string ACCEPT_TYPE_KEY = 'Accept';
    public static string ACCEPT_TYPE_VALUE = 'application/json';
    public static string METHOD_POST = 'POST';
    public static string METHOD_GET = 'GET';
    //public static string TOKEN_URL = 'https://daarconn-sandbox.darglobal.co.uk/api/Sf_Oracle';
    //public static string BASE_URL = 'https://daarconn-sandbox.darglobal.co.uk/v01/Oracle';
    public static string TOKEN_URL = System.label.Oracle_Token_URL;
    public static string BASE_URL = System.label.Oracle_Base_URL;
    public static string AUTHORIZATION_KEY = 'Authorization';
    public static string BEARER_KEY = 'Bearer ';
    
    public static string getToken(){
        map<string,object> parsedResponse = new map<string,object>();
            Oracle__c  oracle = Oracle__c.getValues('Oracle Cred');
            OracleCalloutsWrapper.token to = new OracleCalloutsWrapper.token();
        	if (!Test.isRunningTest()) {
                to.userName = oracle.Username__c;
                to.password = oracle.Password__c;
            } else {
                to.userName = 'testUserName';
                to.password = 'testPassword';
            }
            Http http = new Http();
            HttpRequest req = new HttpRequest();
            system.debug('token payload > '+json.serialize(to));
            req.setBody(json.serialize(to));
            req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
            req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
            req.setMethod(METHOD_POST); 
            req.setEndpoint(TOKEN_URL);
            req.setTimeout(120000);
        if(Test.isRunningTest()){
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            String body = '{"response": "Records Synced"}';
            response.setBody(body);
            response.setStatusCode(200);
            parsedResponse  = (map<string,object>)(object)JSON.deserializeUntyped(response.getBody());
        } else {
            HttpResponse response = http.send(req);
            System.debug('@RR - Response'+response);
            parsedResponse  = (map<string,object>)(object)JSON.deserializeUntyped(response.getBody());
        }
        system.debug('parsedResponse '+parsedResponse.get('token'));
        return string.valueof(parsedResponse.get('token'));
    }
    
    public static httpResponse getConversion(string pFrom,Date fromDate){
        string currDate;
        if(fromDate != null){
            string day = fromDate.Day() > 9 ? string.valueOf(fromDate.Day()) : '0'+fromDate.Day();
            string month = fromDate.Month() > 9 ? string.valueOf(fromDate.Month()) : '0'+fromDate.Month();
            string year = string.valueOf(fromDate.Year());
            currDate = day+'-'+month+'-'+year;
        }
        else{
            currDate = null;
        }
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader('Content-Length', '0');
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_GET);
        System.debug('Endpoint=='+BASE_URL+'/GetConversionRate?p_from='+pFrom+'&date='+currDate);
        req.setEndpoint(BASE_URL+'/GetConversionRate?p_from='+pFrom+'&date='+currDate);//+'&p_to=AED&p_conversion_date='+date.today().format()
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse CreateCampaign(OracleCalloutsWrapper.createCampaign payload){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader('Content-Length', '0');
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_GET);
        req.setBody(JSON.serialize(payload));
        req.setEndpoint(BASE_URL+'/Campaign_Events');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
     public static httpResponse retrieveCampaignCost(string evtId){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader('Content-Length', '0');
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_GET);
        req.setEndpoint(BASE_URL+'/Get_Camp_Cost?Eventid='+evtId);
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse CreateInvoice(list<OracleCalloutsWrapper.CreateInvoice> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/CREATE_Invoice');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse CancelInvoice(list<OracleCalloutsWrapper.CancelInvoice> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/Cancel_Invoice');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse ReverseReceipt(list<OracleCalloutsWrapper.reverseReceipt> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/ReverseReceipt');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse CreateCustomer(OracleCalloutsWrapper.CreateCustomer wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/CREATE_Customer');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse CreateReceipt(list<OracleCalloutsWrapper.CreateReceipt> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/CreateReceipt');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse CreateReceiptApplication(list<OracleCalloutsWrapper.ReceiptApplication> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/ReceiptApplication');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    public static httpResponse CreateReceiptApplication(OracleCalloutsWrapper.AR_ReceiptApplication wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        //req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        if(label.Org == 'Sandbox')
            req.setEndpoint(BASE_URL+'CREATE_AR_RECEIP_APPLIC_BEYOND/1.0/createARApplyReceipt');
        else if(label.Org == 'Production')
            req.setEndpoint(BASE_URL+'CREAT_AR_RECEI_APPLIC_BEY_PROD/1.0/createARApplyReceipt');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    public static httpResponse CreateCreditMemoApplication(OracleCalloutsWrapper.CreditMemoApplicationWrapper wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        if(label.Org == 'Sandbox')
            req.setEndpoint(BASE_URL+'AR_CREDITMEMO_APPLN_BEYOND/1.0/creditMemoApplication');
        else if(label.Org == 'Production')
            req.setEndpoint(BASE_URL+'AR_CRED_MEMO_APPLIC_BEY_PROD/1.0/creditMemoApplication');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    public static httpResponse UnapplyReceiptApplication(list<OracleCalloutsWrapper.UnapplyReceipt> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/UnapplyReceipt');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse ReceiptRefund(OracleCalloutsWrapper.RefundReceipt wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        System.debug('json.serialize(wrapper) ::::: '+ json.serialize(wrapper));
         System.debug('Endpoint=='+BASE_URL+'/Receipt_Refund');
        req.setEndpoint(BASE_URL+'/Receipt_Refund');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse CreateAgreement(list<OracleCalloutsWrapper.CreateAgreement> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/Create_Agreement');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse identifiedReceipt(list<OracleCalloutsWrapper.IdentifiedReceipt> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        System.debug('json.serialize(wrapper) ::::: '+ json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/UnidentifiedToIdentified');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse CreateCreditMemo(list<OracleCalloutsWrapper.CreditMemoApplication> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/CreditMemoApplication');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse CreateCreditMemoApi(list<creditMemoTriggerHandler.CreateCreditMemo> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/CREATE_CMInvoice');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }
    
    public static httpResponse CreateCreditMemoApplyInvoiceApi(list<TransactionTriggerHandler.applyCmInvoice> wrapper){
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader(CONTENT_TYPE_KEY, CONTENT_TYPE_VALUE);
        req.setHeader(ACCEPT_TYPE_KEY, ACCEPT_TYPE_VALUE);
        req.setHeader(AUTHORIZATION_KEY,BEARER_KEY+getToken());
        req.setMethod(METHOD_POST); 
        req.setBody(json.serialize(wrapper));
        req.setEndpoint(BASE_URL+'/Apply_CMInvoice');
        req.setTimeout(120000);
        HttpResponse response = http.send(req);
        return response;
    }    
}