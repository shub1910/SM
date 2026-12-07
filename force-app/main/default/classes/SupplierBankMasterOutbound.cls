//Note: Bank details will be share only for Agency and Customer supplier type

global without sharing class SupplierBankMasterOutbound {


    // static  String MDT_FUSION_AUTH_TOKEN_SETTING = 'MDT_FUSION_INVOICECREATION_TOKEN';
    static  String MDT_FUSION_AUTH_TOKEN_SETTING = 'ORACLE_Authorization';
    static  String MDT_FUSION_SUPPLIER_BANK_MASTER_SETTING='FusionBankSupplierMasterSync';

    //SupplierBankMasterOutbound.sendSupplierBankFromAgencyToFusion(new List<ID>{'a00dx00000DonHOAAZ'});
    public static void sendSupplierBankFromAgencyToFusion(List<Id> agencyIdList) {
        List<Exception__c> LogList = new List<Exception__c>();
        List<Agency__c> supplierToUpdate = new List<Agency__c>();
        Map<id,Agency__c> supplierToUpdateMap = new Map<id,Agency__c>();
        String payload;
        String responseBody;

        try {
            Map<Id, Agency__c> agencyMap = QueryHelper.getAgencyRecords(agencyIdList);
            Map<String, Agency__c> SupplieridAgencyMap = new Map<String, Agency__c>();

            List<SupplierBankInfoWrapper> wrapperList = new List<SupplierBankInfoWrapper>();

            for (Agency__c agency : agencyMap.values()) {
                if(agency.OracleSupplierID__c!=null && agency.Bank_Synced_with_Oracle__c!=true ){
                    SupplierBankInfoWrapper reqObj = new SupplierBankInfoWrapper();
                    reqObj.CurrencyCode = agency.Bank_Currency__c;
                    reqObj.SupplierId = agency.OracleSupplierID__c;
                    reqObj.BankBranchIdentifier = agency.FusionBranchID__c;//agency.Bank_Branch__c;
                    reqObj.IBAN = agency.IBAN_Number__c;
                    reqObj.SWIFT = agency.Swift_Code__c;
                    reqObj.CountryCode =  'AE';//agency.Country_Code__c;
                    reqObj.BankIdentifier = agency.FusionBanknameID__c;
                    reqObj.BankAccountNumber = agency.Bank_Account_Number__c;
                    reqObj.IFSC = agency.IBAN_Number__c;//IFSC_Code__c;

                    wrapperList.add(reqObj);
                    SupplieridAgencyMap.put(agency.OracleSupplierID__c,agency);
                }else{
                    system.debug('OracleSupplierID__c is blank for >>'+ agency.id);
                }
            }

            SupplierBankWrapper suppBankWrap = new SupplierBankWrapper(wrapperList);
            system.debug('suppBankWrap--> ' + suppBankWrap);
            payload = JSON.serialize(suppBankWrap);
            System.debug('Request payload: >>' + payload);

            String authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_AUTH_TOKEN_SETTING);
            HttpResponse response = Utility.OutboundAuthBearerPost(MDT_FUSION_SUPPLIER_BANK_MASTER_SETTING, payload, authToken);

            Integer statusCode = response.getStatusCode();
            responseBody = response.getBody();
            System.debug('Response Status Code: >>' + response.getStatusCode());
            System.debug('Response Headers: >> ' + response.getHeader('Content-Type'));
            System.debug('Response Body: >> ' + response.getBody());


            if (statusCode == 200) {
                if (!String.isEmpty(responseBody)) {
                    SupplierBankResponse responseWrap= (SupplierBankResponse)Json.deserialize(response.getBody(),SupplierBankResponse.class);
                    system.debug('responseWrap>>'+responseWrap);
                    system.debug('responseWrap Response>>'+responseWrap.Response);

                    for(ResOutboundRespWrap resWrap: responseWrap.Response){
                        system.debug('resWrap--> ' + resWrap);
                        system.debug('resWrap.Status--> ' + resWrap.Status);

                        Agency__c supplier = new Agency__c();
                        supplier.id = SupplieridAgencyMap.get(resWrap.SupplierId).Id;
                        Exception__c temp = Logger.createIntegrationLog('INTEGRATION', payload, responseBody, 'Integration Callout', SupplieridAgencyMap.get(resWrap.SupplierId).Id, 'SupplierBankMasterOutbound', 'sendSupplierBankFromAgencyToFusion', resWrap.Status, false);

                        if(resWrap.Status=='Success'){
                            supplier.Bank_Synced_with_Oracle__c = true;
                        }else{
                            supplier.Bank_Synced_with_Oracle__c = false;
                        }
                        supplierToUpdateMap.put(supplier.id,supplier);
                        LogList.add(temp);
                    }
                    supplierToUpdate = supplierToUpdateMap.values();

                } else {
                    //  throw new CalloutException('Success response returned no body.');
                    //  Exception__c temp = Logger.createIntegrationLog('INTEGRATION', payload, responseBody, 'Integration Callout', SupplieridAgencyMap.get(resWrap.SupplierId).Id, 'SupplierBankMasterOutbound', 'sendSupplierBankFromAgencyToFusion', 'Failure', false);

                }
            } else {
                for (SupplierBankInfoWrapper obj : wrapperList) {
                    Exception__c temp = Logger.createIntegrationLog('INTEGRATION', payload, responseBody, 'Integration Callout Exception', agencyMap.values()[0].Id, 'SupplierBankMasterOutbound', 'sendSupplierBankFromAgencyToFusion', 'Failure', false);
                    LogList.add(temp);
                }
            }
        } catch (Exception ex) {
            LogList.add(Logger.createIntegrationExpLog('Exception', ex, 'Integration Exception', null, payload, responseBody));
        } finally {
            if (LogList != null && !LogList.isEmpty()) {
                insert LogList;
            }
            if(supplierToUpdate!=null && supplierToUpdate.size()>0){
                update supplierToUpdate;
            }
        }
    }

    //SupplierBankMasterOutbound.sendSupplierBankFromAccountToFusion(new List<ID>{'500dx00000Dg97ZAAR'});
    public static void sendSupplierBankFromAccountToFusion (List<String> caseIds) {

        List<Exception__c> LogList = new List<Exception__c>();
        List<Case> supplierToUpdate = new List<Case>();
        Map<id,Case> supplierToUpdateMap = new Map<id,Case>();
        String payload;
        String responseBody;

        try {
            system.debug('caseIds >>'+caseIds);
            Map<id,Case> srCaseMap = QueryHelper.getServiceRequestRecords(caseIds);
            Map<String, Case> SupplieridCaseMap = new Map<String, Case>();
            List<SupplierBankInfoWrapper> wrapperList = new List<SupplierBankInfoWrapper>();

            system.debug('srCaseMap >>'+srCaseMap);
            for (Case cs : srCaseMap.values()) {
                if(cs.Refund_Mode_Of_Payment__c == 'Bank Transfer'){
                SupplierBankInfoWrapper reqObj = new SupplierBankInfoWrapper();
                reqObj.CurrencyCode = 'AED';//cs.Currency__c;
                reqObj.SupplierId = cs.Account.OracleSupplierID__c;
                reqObj.BankBranchIdentifier = cs.FusionBranchID__c;//agency.Bank_Branch__c;
                reqObj.IBAN = cs.Account_IBAN__c;
                reqObj.SWIFT = cs.Swift_Code__c;
                reqObj.CountryCode =  'AE';//agency.Country_Code__c;
                reqObj.BankIdentifier = cs.FusionBanknameID__c;
                reqObj.BankAccountNumber = cs.Bank_Account_Number__c;
                reqObj.IFSC = cs.Account_IBAN__c;
                wrapperList.add(reqObj);
                SupplieridCaseMap.put(cs.Account.OracleSupplierID__c,cs);
                }
            }

            system.debug('wrapperList >>'+wrapperList);
            SupplierBankWrapper suppBankWrap = new SupplierBankWrapper(wrapperList);
            system.debug('suppBankWrap--> ' + suppBankWrap);
            payload = JSON.serialize(suppBankWrap);
            System.debug('Request payload: >>' + payload);
            if(wrapperList.isEmpty()){
                system.debug('No Bank details found for the caseId(s) provided');
                return;
            }
            String authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_AUTH_TOKEN_SETTING);
            HttpResponse response = Utility.OutboundAuthBearerPost(MDT_FUSION_SUPPLIER_BANK_MASTER_SETTING, payload, authToken);

            Integer statusCode = response.getStatusCode();
            responseBody = response.getBody();
            System.debug('Response Status Code: ' + response.getStatusCode());
            System.debug('Response Headers: ' + response.getHeader('Content-Type'));
            System.debug('Response Body:- ' + response.getBody());


            if (statusCode == 200) {
                if (!String.isEmpty(responseBody)) {
                    SupplierBankResponse responseWrap= (SupplierBankResponse)Json.deserialize(response.getBody(),SupplierBankResponse.class);
                    system.debug('responseWrap Response>>'+responseWrap.Response);

                    for(ResOutboundRespWrap resWrap: responseWrap.Response){
                        system.debug('resWrap.Status--> ' + resWrap.Status);

                        Case supplierCase = new Case();
                        supplierCase.id = SupplieridCaseMap.get(resWrap.SupplierId).Id;
                        Exception__c temp = Logger.createIntegrationLog('INTEGRATION', payload, responseBody, 'Integration Callout', SupplieridCaseMap.get(resWrap.SupplierId).Id, 'SupplierBankMasterOutbound', 'sendSupplierBankFromAccountToFusion', resWrap.Status, false);

                        if(resWrap.Status=='Success'){
                            supplierCase.Bank_Synced_with_Oracle__c = true;
                        }else{
                            supplierCase.Bank_Synced_with_Oracle__c = false;
                        }
                        supplierToUpdateMap.put(supplierCase.id,supplierCase);
                        LogList.add(temp);
                    }
                    supplierToUpdate = supplierToUpdateMap.values();

                } else {
                    throw new CalloutException('Success response returned no body.');
                }
            } else {
                for (SupplierBankInfoWrapper obj : wrapperList) {
                    Exception__c temp = Logger.createIntegrationLog('INTEGRATION', payload, responseBody, 'Integration Callout Exception', srCaseMap.values()[0].Id, 'SupplierBankMasterOutbound', 'sendSupplierBankFromAccountToFusion', 'Failure', false);
                    LogList.add(temp);
                }
            }

        } catch (Exception ex) {
            LogList.add(Logger.createIntegrationExpLog('Exception', ex, 'Integration Exception', null, payload, responseBody));
        } finally {
            if (LogList != null && !LogList.isEmpty()) {
                insert LogList;
            }
            if(supplierToUpdate!=null && supplierToUpdate.size()>0){
                update supplierToUpdate;
            }
        }

    }

    public static void sendFGRSupplierBankFromAccountToFusion (List<String> invoiceIds) {

        List<Exception__c> LogList = new List<Exception__c>();
        List<Case> supplierToUpdate = new List<Case>();
        Map<id,Case> supplierToUpdateMap = new Map<id,Case>();
        String payload;
        String responseBody;

        try {
            system.debug('invoiceIds >>'+invoiceIds);
            Map<id,AP_Invoice__c> invoiceMap = QueryHelper.getFGRRecords(invoiceIds);
            Map<String, AP_Invoice__c> SupplieridInvoiceMap = new Map<String, AP_Invoice__c>();
            List<SupplierBankInfoWrapper> wrapperList = new List<SupplierBankInfoWrapper>();

            system.debug('invoiceMap >>'+invoiceMap);
            for (AP_Invoice__c inv : invoiceMap.values()) {
                if(inv.Fixed_Guaranteed_Returns__r.Mode_Of_Payment__c == 'Bank Transfer'){
                SupplierBankInfoWrapper reqObj = new SupplierBankInfoWrapper();
                reqObj.SupplierId = inv.Fixed_Guaranteed_Returns__r.Account__r.OracleSupplierID__c;
                reqObj.CurrencyCode = inv.Fixed_Guaranteed_Returns__r.Account_Currency_Type__c;//cs.Currency__c;
                reqObj.SupplierId = inv.Fixed_Guaranteed_Returns__r.Account__r.OracleSupplierID__c;
                reqObj.BankBranchIdentifier = inv.Fixed_Guaranteed_Returns__r.FusionBranchID__c;//agency.Bank_Branch__c;
                reqObj.IBAN = inv.Fixed_Guaranteed_Returns__r.IBAN__c;
                reqObj.SWIFT = inv.Fixed_Guaranteed_Returns__r.Swift_Code__c;
                reqObj.CountryCode =  'AE';//agency.Country_Code__c;
                reqObj.BankIdentifier = inv.Fixed_Guaranteed_Returns__r.FusionBanknameID__c;
                reqObj.BankAccountNumber = inv.Fixed_Guaranteed_Returns__r.Account_Number__c;
                reqObj.IFSC = inv.Fixed_Guaranteed_Returns__r.IBAN__c;
                wrapperList.add(reqObj);
                SupplieridInvoiceMap.put(inv.Fixed_Guaranteed_Returns__r.Account__r.OracleSupplierID__c,inv);
                }
            }

            system.debug('wrapperList >>'+wrapperList);
            SupplierBankWrapper suppBankWrap = new SupplierBankWrapper(wrapperList);
            system.debug('suppBankWrap--> ' + suppBankWrap);
            payload = JSON.serialize(suppBankWrap);
            System.debug('Request payload: >>' + payload);
            if(wrapperList.isEmpty()){
                system.debug('No Bank details found for the FGR(s) provided');
                return;
            }
            String authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_AUTH_TOKEN_SETTING);
            HttpResponse response = Utility.OutboundAuthBearerPost(MDT_FUSION_SUPPLIER_BANK_MASTER_SETTING, payload, authToken);

            Integer statusCode = response.getStatusCode();
            responseBody = response.getBody();
            System.debug('Response Status Code: ' + response.getStatusCode());
            System.debug('Response Headers: ' + response.getHeader('Content-Type'));
            System.debug('Response Body: ' + response.getBody());


            if (statusCode == 200) {
                if (!String.isEmpty(responseBody)) {
                    SupplierBankResponse responseWrap= (SupplierBankResponse)Json.deserialize(response.getBody(),SupplierBankResponse.class);
                    system.debug('responseWrap Response>>'+responseWrap.Response);

                    for(ResOutboundRespWrap resWrap: responseWrap.Response){
                        system.debug('resWrap.Status--> ' + resWrap.Status);

                        // Case supplierCase = new Case();
                        // supplierCase.id = SupplieridInvoiceMap.get(resWrap.SupplierId).Id;
                        Exception__c temp = Logger.createIntegrationLog('INTEGRATION', payload, responseBody, 'Integration Callout', SupplieridInvoiceMap.get(resWrap.SupplierId).FGR_Payment_Schedule__c, 'SupplierBankMasterOutbound', 'sendSupplierBankFromAccountToFusion', resWrap.Status, false);

                        // if(resWrap.Status=='Success'){
                        //     supplierCase.Bank_Synced_with_Oracle__c = true;
                        // }else{
                        //     supplierCase.Bank_Synced_with_Oracle__c = false;
                        // }
                        // supplierToUpdateMap.put(supplierCase.id,supplierCase);
                        LogList.add(temp);
                    }
                    supplierToUpdate = supplierToUpdateMap.values();

                } else {
                    throw new CalloutException('Success response returned no body.');
                }
            } else {
                for (SupplierBankInfoWrapper obj : wrapperList) {
                    Exception__c temp = Logger.createIntegrationLog('INTEGRATION', payload, responseBody, 'Integration Callout Exception', invoiceMap.values()[0].FGR_Payment_Schedule__c, 'SupplierBankMasterOutbound', 'sendSupplierBankFromAccountToFusion', 'Failure', false);
                    LogList.add(temp);
                }
            }

        } catch (Exception ex) {
            LogList.add(Logger.createIntegrationExpLog('Exception', ex, 'Integration Exception', null, payload, responseBody));
        } finally {
            if (LogList != null && !LogList.isEmpty()) {
                insert LogList;
            }
            if(supplierToUpdate!=null && supplierToUpdate.size()>0){
                update supplierToUpdate;
            }
        }

    }


    public class SupplierBankWrapper{
        //public List<SupplierBankInfoWrapper> BankAccounts { get; set; }
        public List<SupplierBankInfoWrapper> SupplierBank { get; set; }

        public SupplierBankWrapper(){}

        public SupplierBankWrapper( List<SupplierBankInfoWrapper> SupplierBanks){
            this.SupplierBank = SupplierBanks;
        }
    }

    public class SupplierBankInfoWrapper {
        Public String CurrencyCode;
        Public String SupplierId;
        Public String BankBranchIdentifier;
        Public String IBAN;
        Public String SWIFT;
        Public String CountryCode;
        Public String BankIdentifier;
        Public String BankAccountNumber;
        Public String IFSC;
    }

    public class SupplierBankResponse{
        public List<ResOutboundRespWrap> Response { get; set; }

        public SupplierBankResponse(){}

        public SupplierBankResponse( List<ResOutboundRespWrap> ResOutboundRespWrapLst){
            this.Response = ResOutboundRespWrapLst;
        }
    }

    public class ResOutboundRespWrap {
        String SupplierId;
        String BankAccountNumber;
        String SupplierSiteId;
        String SupplierSite;
        String BusinessUnit;
        String IBAN;
        String SWIFT;
        String IFSC;
        String CountryCode;
        String CurrencyCode;
        String Status;
        String ErrorCode;
        String ErrorReason;
        String ErrorDetails;
    }
}