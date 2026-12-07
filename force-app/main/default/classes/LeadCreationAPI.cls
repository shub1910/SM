@RestResource(urlMapping='/LeadCreation/')
global with sharing class LeadCreationAPI {
   

    @HttpPost
    global static void LeadCreationAPIMethod() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<Lead> leadInsertList = new List<Lead>();   
        
       try {

            List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            System.debug('requestDataList >> '+ requestDataList);

            Boolean sfIdMissingFlag = false;
            if(!requestDataList.isEmpty()) {
                
                for(RequestBodyData bodyData : requestDataList){
                    Lead newobj = new Lead();
                    ResponseWrapper resp;
                    if(!String.isBlank(bodyData.Email)) {
                        
                        newobj.Salutation = bodyData.saluation;
                        newobj.FirstName = bodyData.firstName;
                        newobj.MiddleName = bodyData.middleName;
                        newobj.LastName = bodyData.lastName;
                        newobj.Arabic_Customer_Name__c = bodyData.fullNameInArabic;
                        newobj.Date_Of_Birth__c = date.parse(bodyData.birthdate);
                        newobj.GenderIdentity = bodyData.gender;
                        newobj.Mobile_Country_Code__c = bodyData.mobileCountryCode;
                        newobj.MobilePhone = bodyData.mobile;
                        newobj.Email = bodyData.email;
                        newobj.Nationality__c = bodyData.nationality;
                        newobj.Passport__c = bodyData.passport;
                        newobj.Passport_Expiry_Date__c = date.parse(bodyData.passportExpiryDate);
                        newobj.Passport_Issue_Place__c = bodyData.PassportIssuePlace;
                        newobj.National_Id__c = bodyData.EmiratesId;
                        newobj.National_Id_Expiry_Date__c = date.parse(bodyData.eidExpiryDate);

                        newobj.Budget__c = bodyData.Budget;
                        newobj.Product_Requirements__c = bodyData.propertyRequirement;
                        newobj.Property_Stage__c = bodyData.propertyStage;
                        newobj.City__c = bodyData.StateProvince;
                        newobj.Location_Constraints__c = bodyData.locationConstraints;
                        newobj.Call_Back_Date_Time__c = Utility.getDateTime(bodyData.callBackDateTime); //formate: '10/14/2011 11:46:12 PM'
                        newobj.Description = bodyData.Description;


                        newobj.Company = bodyData.CompanyName;
                        newobj.Trade_License_Number__c = bodyData.TradeLicenseNumber;
                        newobj.Trade_License_Expiry_Date__c = date.parse(bodyData.tradeLicenseExpiryDate);
                        
                        
                        leadInsertList.add(newobj);
                    }else{
                        if(!sfIdMissingFlag){
                            string errorMessage='Email missing Leads will not be created Salesforce';
                            resp = new ResponseWrapper('Failure',400,errorMessage, '');
                            responseList.add(resp);
                            sfIdMissingFlag=true;
                        }
                    }		
                }
            }

            if(!leadInsertList.isEmpty()){
		
                Database.SaveResult[] uResults = Database.Insert(leadInsertList,false);
                for(Integer i = 0; i < uResults.size(); i++){
                    if(uResults[i].isSuccess()) {
                        string resMessage='Lead Inserted Successfully.';
                        responseList.add(new ResponseWrapper('Success',200,resMessage, leadInsertList[i].id));
                    } else {                        
                        string resMessage=uResults[i].getErrors().toString();
                        responseList.add(new ResponseWrapper('Failure',400,resMessage, uResults[i].getId()));
                    }
                }
            
            }


        } catch(Exception ex) {
            system.debug('ex>>'+ex.getmessage());
           string resMessage=ex.getmessage();
           responseList.add( new ResponseWrapper('Failure',400,resMessage,''));
       } finally {
           system.debug('final responseList >>'+responseList);
           res.addHeader('Content-Type', 'application/json');
           res.responseBody = Blob.valueOf(JSON.serialize(responseList));
       }
   }


   global class RequestBodyData {
    String saluation;
    String firstName;
    String middleName;
    String lastName;
    String fullNameInArabic;
    String birthdate;
    String gender;
    String maritalStatus;
    String mobileCountryCode;
    String mobile;
    String email;
    
    String Budget;
    String propertyRequirement;
    String PropertyStage;
    
    String LocationConstraints;
    string StateProvince;
    String CallBackDateTime;
    String Description;

    String CompanyName;
    String TradeLicenseNumber;
    String TradeLicenseExpiryDate;

    String EmiratesId;
    String eidExpiryDate;
    String nationality;
    String passport;
    String passportExpiryDate;
    String PassportIssuePlace;


}

global class ResponseWrapper {
    global String status;
    global integer statusCode;
    global String message;
    global String SFID;

    global ResponseWrapper() {}
    
    global ResponseWrapper(String status,Integer statusCode,String message,String SFID) {
        this.status = status;
        this.statusCode = statusCode;
        this.Message = message;
        this.SFID = SFID;
    }

}

}