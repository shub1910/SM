@RestResource(urlMapping='/SupplierMasterStatusUpdate/')
global without sharing class SupplierMasterOutbound {
    
    static String MDT_FUSION_AUTH_TOKEN_SETTING = 'ORACLE_Authorization';
    static  String MDT_FUSION_SUPPLIERMASTER_SETTING='FusionSupplierMasterSync';
    
    static String supplierClass = 'Refund Customer';
    public static void sendSupplierFromEMPToFusion(List<Id> UserIdList) {
        List<Exception__c> LogList = new List<Exception__c>();
        String payload;
        String responseBody;
        
        try {
            Map<Id, User> userIdMap = QueryHelper.getUserRecords(UserIdList);
            List<SupplierInfoWrapper> wrapperList = new List<SupplierInfoWrapper>();
            
            Map<String,String> emailRecidMap = new map<String,String>();
            for (User usr : userIdMap.values()){
                SupplierInfoWrapper reqObj = new SupplierInfoWrapper();
                emailRecidMap.put(usr.Email,usr.id);
                reqObj.RECORD_ID = usr.Id;
                reqObj.SupplierId = usr.OracleSupplierID__c;
                //reqObj.ProcurementBU = 'Samana Star Real Estate Development LLC'; //ag.Related_Entity__c;
                reqObj.TaxRegistrationExpiryDate = ''; // ag.RERA_License_Expiry__c != null ? String.valueOf(ag.RERA_License_Expiry__c) : '';
                reqObj.ExternalBrokersExpiryDateOfTradeLicence = '';//ag.Trade_License_Expiry__c != null ? String.valueOF(ag.Trade_License_Expiry__c) : '' ;
                reqObj.Country = usr.Country!=null?usr.Country:'United Arab Emirates';
                reqObj.Emirate = !String.isBlank(usr.City) ? usr.City : (reqObj.Country == 'United Arab Emirates' ? 'Dubai' : reqObj.Country);  //'Dubai';
                reqObj.TradeLicenseNumber = ''; //ag.Trade_License_Number__c != null ? String.valueOf(ag.Trade_License_Number__c) : '';
                reqObj.BankBranchId = ''; //ag.Bank_Account_Number__c;
                reqObj.ContactLastName = usr.LastName;
                reqObj.ContactPhone = usr.MobilePhone;
                reqObj.AddressLine1 = String.valueOF('Dubai');//'';//'Dubai';
                reqObj.SupplierClassification = 'Staff'; // ag.Commission__c != null ? String.valueOf(ag.Commission__c) : '';
                reqObj.SupplierName = usr.Name+'-'+usr.Alias;
                reqObj.TaxRegistrationNumber = ''; //ag.Company_Trade_License_Registration_Type__c;
                reqObj.ContactEmail = usr.Email;
                reqObj.RegistrationStatusCode = '';
                reqObj.EffectiveFrom = ''; //ag.Contract_Effective_Date__c != null ? String.valueOF(ag.Contract_Effective_Date__c) : '';
                reqObj.ContactFax = '';
                //reqObj.TaxRegimeCode = '';
                reqObj.ContactFirstName =  usr.FirstName!=null ? usr.FirstName: usr.LastName ;
                reqObj.ContactEffectiveFrom = ''; //ag.Contract_Effective_Date__c != null ? String.valueOF(ag.Contract_Effective_Date__c) : '';
                reqObj.BankId = usr.Account.Bank_Account_Number__c;
                reqObj.Account_IBAN = usr.Account.IBAN_Number__c;
                reqObj.EffectiveTo = ''; //ag.Contract_Effective_Date__c != null ? String.valueOF(ag.Contract_Effective_Date__c) : '';
                
                wrapperList.add(reqObj);
            }
            
            if(wrapperList!=null && wrapperList.size()>0){
                
                ResponseSupplierWrapper resWrap = new ResponseSupplierWrapper('Salesforce', wrapperList);
                system.debug('resWrap--> '+resWrap);
                payload = JSON.serialize(resWrap);
                payload = payload.replaceAll('null', '""');
                String authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_AUTH_TOKEN_SETTING);
                HttpResponse response = Utility.OutboundAuthBearerPost(MDT_FUSION_SUPPLIERMASTER_SETTING, payload, authToken);
                
                Integer statusCode = response.getStatusCode();
                responseBody = response.getBody();
                System.debug('Response Body: ' + response.getBody());
                
                if (statusCode == 200) {
                    if (!String.isEmpty(responseBody)) {
                        Map<Id, User> userUpdates = new Map<Id, User>();
                        Map<String, Object> parsedResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
                        List<Object> responseList = (List<Object>) parsedResponse.get('Response');
                        String responseBodyChild;
                        for (SupplierInfoWrapper obj : wrapperList) {
                            for (Object responseObj : responseList) {
                                responseBodyChild = JSON.serialize(responseObj);
                                Map<String, Object> responseMap = (Map<String, Object>) responseObj;
                                String recordId = (String) responseMap.get('RECORD_ID');
                                if (recordId != null && recordId == obj.RECORD_ID ) {
                                    String supplierId = String.valueOf(responseMap.get('SupplierId'));
                                    String supplierName = (String) responseMap.get('SupplierName');
                                    String OperationStatus = (String) responseMap.get('OperationStatus');
                                    String supplierNumber = String.valueOf(responseMap.get('SupplierNumber'));
                                    String syncStatus = (String) responseMap.get('OperationStatus');
                                    
                                    System.debug('supplierId ' + supplierId);
                                    System.debug('OperationStatus ' + OperationStatus);
                                    
                                    User userToUpdate = new User();
                                    userToUpdate.Id = obj.RECORD_ID;//emailRecidMap.get(obj.ContactEmail);
                                    userToUpdate.OracleSupplierID__c = supplierId;
                                    userToUpdate.OracleSycned__c = operationStatus;
                                    userToUpdate.Supplier_Number__c = supplierNumber;
                                    userToUpdate.Sync_Status__c = syncStatus;
                                    
                                    userUpdates.put(obj.RECORD_ID, userToUpdate);
                                    
                                    
                                    Exception__c temp = Logger.createIntegrationLog(
                                        'INTEGRATION', payload, responseBodyChild,
                                    'Integration Callout', obj.RECORD_ID,
                                    'SupplierMasterOutbound','sendSupplierFromEMPToFusion',
                                    OperationStatus, false
                                        );
                                    temp.User__c = obj.RECORD_ID;
                                    LogList.add(temp);
                                    
                                }
                                
                            }
                            
                        }
                        update userUpdates.values();
                    } else {
                        throw new CalloutException('Success response returned no body.');
                    }
                } else {
                    for (SupplierInfoWrapper obj : wrapperList) {
                        Exception__c temp = Logger.createIntegrationLog(
                            'INTEGRATION',
                        payload,
                        responseBody,
                        'Integration Callout Exception',
                        obj.RECORD_ID,
                        'SupplierMasterOutbound',
                        'sendSupplierFromEMPToFusion',
                        'Failure',
                        false
                            );
                        temp.User__c = obj.RECORD_ID;
                        LogList.add(temp);
                    }
                }
                
            }
            
        } catch (Exception ex) {
            LogList.add(Logger.createIntegrationExpLog('Exception', ex,'Integration Exception',null,payload , responseBody));
        } finally {
            if (LogList != null && !LogList.isEmpty()) {
                insert LogList;
            }
        }
    }
    public static void sendFGRSupplierFromAccountToFusion(List<Id> AccIdList){
        supplierClass = 'FGR customer';
        sendSupplierFromAccountToFusion(AccIdList);
    }

    public static void sendSupplierSyncFromAccountToFusion(List<Id> AccIdList){
        supplierClass = 'Customer';
        sendSupplierFromAccountToFusion(AccIdList);
    }

    public static void sendSupplierFromAccountToFusion(List<Id> AccIdList) {
        List<Exception__c> LogList = new List<Exception__c>();
        String payload;
        String responseBody;
        
        try {
            Map<Id, Account> AccountIdMap = QueryHelper.getAccountRecords(AccIdList);
            List<SupplierInfoWrapper> wrapperList = new List<SupplierInfoWrapper>();
            List<Country_Timezone_Mapping__mdt> countryMappings = [SELECT Id, Country_Name__c, Oracle_Country_Name__c FROM Country_Timezone_Mapping__mdt WHERE Oracle_Country_Name__c != null];
            
            Map<String, String> countryToOracleCountryMap = new Map<String, String>();
            for (Country_Timezone_Mapping__mdt mapping : countryMappings) {
                countryToOracleCountryMap.put(mapping.Country_Name__c, mapping.Oracle_Country_Name__c);
            }
            for (Account acc : accountIdMap.values()) {
                //    system.debug('Supplier_Agreements__c-->'+ag.Synced_Broker_Agreements__c);
                SupplierInfoWrapper reqObj = new SupplierInfoWrapper();
                //Id Recordid;
                String countryValue = String.isNotBlank(acc.Country__c) ? acc.Country__c : 
                                    (String.isNotBlank(acc.Country_of_Residence__c) ? 
                                    acc.Country_of_Residence__c :acc.Nationality__c);
                                        
                if (countryToOracleCountryMap.containsKey(countryValue)) {
                    countryValue = countryToOracleCountryMap.get(countryValue);
                }
                reqObj.RECORD_ID = acc.Id;
                reqObj.SupplierId = acc.OracleSupplierID__c;
                reqObj.ProcurementBU = ''; //''; //ag.Related_Entity__c;
                reqObj.TaxRegistrationExpiryDate = ''; // ag.RERA_License_Expiry__c != null ? String.valueOf(ag.RERA_License_Expiry__c) : '';
                reqObj.ExternalBrokersExpiryDateOfTradeLicence = '';//ag.Trade_License_Expiry__c != null ? String.valueOF(ag.Trade_License_Expiry__c) : '' ;
                reqObj.Country = countryValue;
                if(acc.Country__c=='United Arab Emirates'){
                    reqObj.Emirate = acc.City__c!=null?acc.City__c:'Dubai';//acc.City__c;
                } else {
                    reqObj.Emirate = acc.City__c!=null?acc.City__c: acc.Country__c;
                }
                reqObj.TradeLicenseNumber = acc.Trade_License_Number__c != null ? String.valueOf(acc.Trade_License_Number__c) : '';
                reqObj.BankBranchId = acc.Bank_Account_Number__c;
                reqObj.ContactLastName = acc.Name;
                reqObj.ContactPhone = acc.Mobile_Number__c;
                reqObj.AddressLine1 = acc.Address_Line_1__c!=null?acc.Address_Line_1__c:String.valueOF('Dubai');//acc.Address_Line_1__c;
                reqObj.SupplierClassification = supplierClass;//''; // ag.Commission__c != null ? String.valueOf(ag.Commission__c) : '';
                reqObj.SupplierName = acc.Name;
                reqObj.TaxRegistrationNumber = ''; //ag.Company_Trade_License_Registration_Type__c;
                 //acc.Country__c;
                reqObj.ContactEmail = acc.Email_Address__c;
                reqObj.RegistrationStatusCode = '';
                reqObj.EffectiveFrom = ''; //ag.Contract_Effective_Date__c != null ? String.valueOF(ag.Contract_Effective_Date__c) : '';
                reqObj.ContactFax = '';
                reqObj.ContactFirstName =  acc.FirstName!=null?acc.FirstName:acc.Name;
                reqObj.ContactEffectiveFrom = ''; //ag.Contract_Effective_Date__c != null ? String.valueOF(ag.Contract_Effective_Date__c) : '';
                reqObj.BankId = acc.Bank_Account_Number__c;
                reqObj.Account_IBAN = acc.IBAN_Number__c;
                reqObj.EffectiveTo = ''; //ag.Contract_Effective_Date__c != null ? String.valueOF(ag.Contract_Effective_Date__c) : '';
                
                wrapperList.add(reqObj);
                
            }
            ResponseSupplierWrapper resWrap = new ResponseSupplierWrapper('Salesforce', wrapperList);
            system.debug('resWrap--> '+resWrap);
            payload = JSON.serialize(resWrap);
            payload = payload.replaceAll('null', '""');
            system.debug('payload>>>>--'+payload);
            String authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_AUTH_TOKEN_SETTING);
            HttpResponse response = Utility.OutboundAuthBearerPost(MDT_FUSION_SUPPLIERMASTER_SETTING, payload, authToken);
            
            Integer statusCode = response.getStatusCode();
            responseBody = response.getBody();
            // Log full response details for debugging
            System.debug('Response Status Code: ' + response.getStatusCode());
            System.debug('Response Headers: ' + response.getHeader('Content-Type'));
            System.debug('Response Body: ' + response.getBody());
            if (statusCode == 200) {
                
                
                if (!String.isEmpty(responseBody)) {
                    Map<Id, Account> accountUpdates = new Map<Id, Account>();
                    
                    Map<String, Object> parsedResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
                    List<Object> responseList = (List<Object>) parsedResponse.get('Response');
                    
                    for (SupplierInfoWrapper obj : wrapperList) {
                        
                        for (Object responseObj : responseList) {
                            Map<String, Object> responseMap = (Map<String, Object>) responseObj;
                            String recordId = (String) responseMap.get('RECORD_ID');
                            if (recordId != null && recordId == obj.RECORD_ID ) {
                                String supplierId = String.valueOf(responseMap.get('SupplierId'));
                                String supplierName = (String) responseMap.get('SupplierName');
                                String OperationStatus = (String) responseMap.get('OperationStatus');
                                
                                Account accountToUpdate = new Account();
                                accountToUpdate.Id = obj.RECORD_ID;
                                accountToUpdate.OracleSupplierID__c = supplierId;
                                accountToUpdate.OracleSycned__c = operationStatus;
                                accountUpdates.put(obj.RECORD_ID, accountToUpdate);
                            }
                        }
                        
                        Exception__c temp = Logger.createIntegrationLog(
                            'INTEGRATION', payload,  responseBody,
                        'Integration Callout',obj.RECORD_ID,'SupplierMasterOutbound',
                        'sendSupplierFromAccountToFusion', 'Success',false
                            );
                        temp.Account__c = obj.RECORD_ID;
                        LogList.add(temp);
                    }
                    update accountUpdates.values();
                } else {
                    throw new CalloutException('Success response returned no body.');
                }
            } else {
                for (SupplierInfoWrapper obj : wrapperList) {
                    Exception__c temp = Logger.createIntegrationLog(
                        'INTEGRATION',
                    payload,
                    responseBody,
                    'Integration Callout Exception',
                    obj.RECORD_ID,
                    'SupplierMasterOutbound',
                    'sendSupplierFromAccountToFusion',
                    'Failure',
                    false
                        );
                    temp.Account__c = obj.RECORD_ID;
                    LogList.add(temp);
                }
            }
            
        } catch (Exception ex) {
            LogList.add(Logger.createIntegrationExpLog('Exception', ex,'Integration Exception',null,payload , responseBody));
        }
        if (LogList != null && !LogList.isEmpty()) {
                insert LogList;
            }
    }
    
    
    public static void sendNewSuplliersToFusion(List<Id> agencyIdList) {
        sendSupplierFromAgencyToFusion(agencyIdList);
    }
    
    public static void sendSupplierFromAgencyToFusion(List<Id> agencyIdList) {
        List<Exception__c> LogList = new List<Exception__c>();
        String payload;
        String responseBody;
        
        try {
            Map<Id, Agency__c> AgencyMap = QueryHelper.getAgencyRecords(agencyIdList);
            List<SupplierInfoWrapper> wrapperList = new List<SupplierInfoWrapper>();
            
            Map<String,String> emailRecidMap = new map<String,String>();
            for (Agency__c ag : AgencyMap.values()) {
                system.debug('Supplier_Agreements__c-->'+ag.Synced_Broker_Agreements__c);
                SupplierInfoWrapper reqObj = new SupplierInfoWrapper();
                //Id Recordid;
                emailRecidMap.put(ag.Company_Email__c,ag.Id);
                reqObj.RECORD_ID = ag.Id;
                reqObj.SupplierId = ag.OracleSupplierID__c;
                reqObj.ProcurementBU = ag.Related_Entity__r.Name;
                reqObj.TaxRegistrationExpiryDate = ag.RERA_License_Expiry__c != null ? String.valueOf(ag.RERA_License_Expiry__c) : '';
                reqObj.ExternalBrokersExpiryDateOfTradeLicence = ag.Trade_License_Expiry__c != null ? String.valueOF(ag.Trade_License_Expiry__c) : '' ;
                if(ag.Country1__c=='United Arab Emirates'){
                    reqObj.Emirate = ag.Cities__c!=null?ag.Cities__c:'Dubai';//acc.City__c;
                } else {
                    reqObj.Emirate = ag.Cities__c!=null?ag.Cities__c: ag.Country1__c;
                }
                // if(ag.Country1__c=='United Arab Emirates')
                //     reqObj.Emirate = ag.City1__c!=null?ag.City1__c:'Dubai';//ag.City1__c;
                reqObj.TradeLicenseNumber = ag.Trade_License_Number__c != null ? String.valueOf(ag.Trade_License_Number__c) : '';
                reqObj.BankBranchId = ag.Bank_Account_Number__c;
                reqObj.ContactLastName = ag.Name;//ag.Last_Name__c;//'TestContactLN';
                reqObj.ContactPhone = ag.Company_Phone__c;
                reqObj.AddressLine1 = !String.isBlank(ag.Address_With_Country__c) ? ag.Address_With_Country__c : String.valueOF('Dubai');
                reqObj.SupplierClassification = 'Broker';//ag.Commission__c != null ? String.valueOf(ag.Commission__c) : '';
                reqObj.SupplierName = ag.Name;
                reqObj.TaxRegistrationNumber = ag.TRN__c;//Company_Trade_License_Registration_Type__c;
                reqObj.Country = ag.Country1__c!=null? ag.Country1__c:'United Arab Emirates';
                reqObj.ContactEmail = ag.Company_Email__c;
                reqObj.RegistrationStatusCode = '';
                reqObj.EffectiveFrom = ag.Contract_Effective_Date__c != null ? String.valueOF(ag.Contract_Effective_Date__c) : '';
                reqObj.ContactFax = '';
                //reqObj.TaxRegimeCode = '';
                reqObj.ContactFirstName = ag.Name;//ag.First_Name__c;//'TestContactFN';
                reqObj.ContactEffectiveFrom = ag.Contract_Effective_Date__c != null ? String.valueOF(ag.Contract_Effective_Date__c) : '';
                reqObj.BankId = ag.Bank_Account_Number__c;
                reqObj.Account_IBAN = ag.IBAN_Number__c;
                reqObj.EffectiveTo = ag.Contract_Effective_Date__c != null ? String.valueOF(ag.Contract_Effective_Date__c) : '';
                
                wrapperList.add(reqObj);
                
            }
            ResponseSupplierWrapper resWrap = new ResponseSupplierWrapper('Salesforce', wrapperList);
            system.debug('resWrap--> '+resWrap);
            payload = JSON.serialize(resWrap);
            payload = payload.replaceAll('null', '""');
            String authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_AUTH_TOKEN_SETTING);
            HttpResponse response = Utility.OutboundAuthBearerPost(MDT_FUSION_SUPPLIERMASTER_SETTING, payload, authToken);
            
            Integer statusCode = response.getStatusCode();
            responseBody = response.getBody();
            System.debug('Response Body: ' + response.getBody());
            if (statusCode == 200) {
                if (!String.isEmpty(responseBody)) {
                    Map<Id, Agency__c> agencyUpdates = new Map<Id, Agency__c>();
                    Map<String, Object> parsedResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
                    List<Object> responseList = (List<Object>) parsedResponse.get('Response');
                    for (SupplierInfoWrapper obj : wrapperList) {
                        
                        for (Object responseObj : responseList) {
                            Map<String, Object> responseMap = (Map<String, Object>) responseObj;
                            String recordId = (String) responseMap.get('RECORD_ID');
                            if (recordId != null && recordId == obj.RECORD_ID ) {
                                String supplierId = String.valueOf(responseMap.get('SupplierId'));
                                String supplierName = (String) responseMap.get('SupplierName');
                                String OperationStatus = (String) responseMap.get('OperationStatus');
                                String supplierNumber = String.valueOf(responseMap.get('SupplierNumber'));
                                String syncStatus = (String) responseMap.get('OperationStatus');
                                
                                //System.debug('recordId Account ' + obj.RECORD_ID);
                                System.debug('supplierId Account ' + supplierId);
                                System.debug('OperationStatus Account ' + OperationStatus);
                                
                                Agency__c agencyToUpdate = new Agency__c();
                                agencyToUpdate.Id = obj.RECORD_ID;//emailRecidMap.get(obj.ContactEmail);
                                agencyToUpdate.OracleSupplierID__c = supplierId;
                                agencyToUpdate.OracleSycned__c = operationStatus;
                                agencyToUpdate.Supplier_Number__c = supplierNumber;
                                agencyToUpdate.Sync_Status__c = syncStatus;
                                agencyUpdates.put(obj.RECORD_ID, agencyToUpdate);
                            }
                        }
                        
                        Exception__c temp = Logger.createIntegrationLog(
                            'INTEGRATION',
                        payload,
                        responseBody,
                        'Integration Callout',
                        obj.RECORD_ID,
                        'SupplierMasterOutbound',
                        'sendSupplierFromAgencyToFusion',
                        'Success',
                        false
                            );
                        temp.Agency__c = obj.RECORD_ID;
                        LogList.add(temp);
                    }
                    update agencyUpdates.values();
                } else {
                    throw new CalloutException('Success response returned no body.');
                }
            } else {
                for (SupplierInfoWrapper obj : wrapperList) {
                    Exception__c temp = Logger.createIntegrationLog(
                        'INTEGRATION', payload,  responseBody,
                    'Integration Callout Exception',obj.RECORD_ID, 'SupplierMasterOutbound',
                    'sendSupplierFromAgencyToFusion', 'Failure',  false
                        );
                    temp.Agency__c = obj.RECORD_ID;
                    LogList.add(temp);
                }
            }
        } catch (Exception ex) {
            LogList.add(Logger.createIntegrationExpLog('Exception', ex,'Integration Exception',null,payload , responseBody));
        } finally {
            if (LogList != null && !LogList.isEmpty()) {
                insert LogList;
            }
        }
    }
    
    public static void authenticate(){
        MetadataService objMetadataService = MetadataService.getInstance();
        IntegrationDetails__mdt objIntDetail = objMetadataService.getIntegrationDetails('');
    }
    
    
    //OutBound to update status
    public class ReqInboundStatusData {
        String SFID;
        String AgencyNumber;
        String OracleStatus;
    }
    public class ResponseWrapper {
        String status;
        integer statusCode;
        String message;
        String fusionAgencyNumber;
        String SFID;
        
        public ResponseWrapper() {}
        
        public ResponseWrapper(String status,Integer statusCode,String message,String fusionID,String SFID) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.fusionAgencyNumber = fusionID;
            this.SFID = SFID;
        }
        
    }
    
    public class ResponseSupplierWrapper{
        public List<SupplierInfoWrapper> Suppliers { get; set; }
        public String SupplierSource { get; set; }
        
        public ResponseSupplierWrapper(){}
        
        public ResponseSupplierWrapper(String SupplierSource, List<SupplierInfoWrapper> Suppliers){
            this.Suppliers = Suppliers;
            this.SupplierSource = SupplierSource;
            
        }
    }
    public class SupplierInfoWrapper {
        Public   String RECORD_ID;
        Public   String SupplierId;
        Public  String ProcurementBU;
        Public  String TaxRegistrationExpiryDate;
        Public  String ExternalBrokersExpiryDateOfTradeLicence;
        Public  String Emirate;
        Public  String TradeLicenseNumber;
        Public String BankBranchId;
        Public String ContactLastName;
        Public String ContactPhone;
        Public String AddressLine1;
        Public String SupplierClassification;
        Public String SupplierName;
        Public String TaxRegistrationNumber;
        Public String Country;
        Public String ContactEmail;
        Public String RegistrationStatusCode;
        Public String EffectiveFrom;
        Public String ContactFax;
        Public String TaxRegimeCode='';
        Public String ContactFirstName;
        Public String ContactEffectiveFrom;
        Public String BankId;
        Public String Account_IBAN;
        Public String EffectiveTo;
        
    }
    public class ResOutboundStatusData {
        String recordID;
        String code;
        String message;
        String status;
    }
}