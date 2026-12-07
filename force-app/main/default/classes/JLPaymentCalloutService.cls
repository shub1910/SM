public with sharing class JLPaymentCalloutService  {
    
   // static  String MDT_FUSION_TOKEN_SETTING='FusionBasicAuthToken';
    static  String MDT_FUSION_TOKEN_SETTING='OIC_Authorization';
    static  String MDT_GL_INVIOCE_CALLOUT_SETTING='fusionJournalLinesCreateUpdate';
    static  String MDT_GL_RECIEPT_CALLOUT_SETTING='fusionJournalLinesCreateUpdate';
    static  String MDT_GL_RECIEPT_APPLICATION_CALLOUT_SETTING='fusionApplicationEntries';
    static  String MDT_GL_CREDIT_MEMO_APPLICATION_CALLOUT_SETTING='fusionApplicationEntries';
    static  String MDT_GL_CREDIT_MEMO_CALLOUT_SETTING='fusionJournalLinesCreateUpdate';
    static  String MDT_GL_DEBIT_MEMO_CALLOUT_SETTING='fusionJournalLinesCreateUpdate';
    static  String MDT_GL_PDC_CALLOUT_SETTING='fusionJournalLinesCreateUpdate';
    static  String MDT_GL_MERCHANT_SETTLEMENT_CALLOUT_SETTING='fusionJournalLinesCreateUpdate';
    static  String MDT_SYNC_ALLOWED_SETTING='OracleSyncAllowed';
    static String MDT_FUSION_RECEIPT_APPLICATION_TOKEN = 'ORACLE_Authorization';
    static String MDT_FUSION_CREDIT_MEMO_APPLICATION_TOKEN = 'ORACLE_Authorization';
   
    // JLPaymentCalloutService.InvoicePushCallout(new list<ID>{'a0VD70000047zO4MAI'})
    public static void InvoicePushCallout(List<Id> InvoiceIdList){


        List<JLPaymentCalloutHelper.JournalLineWraper> payloadRecordList;
        JLPaymentCalloutHelper.ResOutboundStatusData resWrap;
        List<JLPaymentCalloutHelper.ResponseBodyWrap> resWrapLst;
       // Set<Invoice__c> invoicesToUpdate = new Set<Invoice__c>();
        map<id,Invoice__c> invoicesMapToUpdate = new Map<Id,Invoice__c>();
        List<Exception__c> LogList= new List<Exception__c>();

        Map<id,Invoice__c> InvoiceMap = QueryHelper.getInvoiveRecords(InvoiceIdList);
        string paylaod;
        String responseStr;
        system.debug('InvoiceMap>>'+InvoiceMap);
        
        if(InvoiceMap!=null && InvoiceMap.size()>0){
            payloadRecordList = JLPaymentCalloutHelper.InvoiceCalloutData(InvoiceMap.values());
            
            paylaod = JSON.serialize(payloadRecordList);
            system.debug('paylaod>>'+paylaod);

            if(payloadRecordList!=null && payloadRecordList.size()>0){
                Map<Id, String> recordToPayload = new Map<Id, String>();
                for(JLPaymentCalloutHelper.JournalLineWraper wrap : payloadRecordList){
                    recordToPayload.put(wrap.RecordId, JSON.serialize(wrap));
                }
                try{
                    String authToken = Utility.getBasicAuthToken(MDT_FUSION_TOKEN_SETTING);

                    paylaod = paylaod.replaceAll('null', '""');
                    paylaod = paylaod.replaceAll('CurrencyType', 'Currency');

                    httpResponse response = Utility.OutboundAuthBearerPost(MDT_GL_INVIOCE_CALLOUT_SETTING,paylaod,authToken);
                    responseStr=Utility.getResponseString(response);
                    if(response.getStatusCode() == 200){
                        system.debug('response body>> '+response.getBody());
                        resWrap = (JLPaymentCalloutHelper.ResOutboundStatusData)Json.deserialize(response.getBody(),JLPaymentCalloutHelper.ResOutboundStatusData.class);
                        system.debug('response resWrap>> '+resWrap);

                        Map<String, Object> meta = (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
                        String jsonResp = meta.get('P_JSON_RESPONSE') != null ? JSON.serialize(meta.get('P_JSON_RESPONSE')) : '';

                        if(jsonResp != '' && jsonResp != null){
                            resWrapLst = (List<JLPaymentCalloutHelper.ResponseBodyWrap>)Json.deserialize(jsonResp, List<JLPaymentCalloutHelper.ResponseBodyWrap>.class);
                            system.debug('resWrapLst>> '+resWrapLst);
                            if(!resWrapLst.isEmpty()){
                                String ResWrapStr;
                                for(JLPaymentCalloutHelper.ResponseBodyWrap respWrap1 :resWrapLst){
                                    system.Debug('RN respWrap1 ==>'+respWrap1);
                                    ResWrapStr = JSON.serialize(respWrap1);
                                    Invoice__c invoiceRec = new Invoice__c();
                                    invoiceRec.Id = respWrap1.record_id;
                                    invoiceRec.Response_Message__c = respWrap1.message;
                                    if(respWrap1.paas_id != null && String.valueOf(respWrap1.paas_id)!='-1'){
                                        invoiceRec.OIC_Paas_Id__c = respWrap1.paas_id;
                                    }
                                    
                                   // if(!respWrap1.message.contains('RecordId Already Exists')){
                                        if(invoiceRec.OIC_Paas_Id__c!=null && String.valueOf(invoiceRec.OIC_Paas_Id__c)!='-1'){
                                            invoiceRec.Synched__c=true;
                                        }else{
                                            invoiceRec.Synched__c=false;
                                        }
                                  //  }
                                  
                                    invoicesMapToUpdate.put(invoiceRec.id,invoiceRec);

                                    LogList.add(Logger.createIntegrationLog('INTEGRATION', recordToPayload.get(respWrap1.record_id), ResWrapStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'InvoicePushCallout','Success', false));
                                }
                            }
                            
                        }else{
                            LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', null,  'JLPaymentCalloutService', 'InvoicePushCallout','Success', false));
                        }
                        
                    }
                    else{
                        system.debug('Response>>'+response);
                        LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout Exception', payloadRecordList[0].RecordId,  'JLPaymentCalloutService', 'InvoicePushCallout','Failure', false));                        
                    }

                }catch(exception ex){
                    system.debug('ex>>'+ex.getmessage());
                    LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
                }finally {
                    system.debug('LogList>>'+LogList);
                    insert LogList;
                    if(!invoicesMapToUpdate.values().isEmpty()){
                        system.debug('invoicesMapToUpdate.values()>>'+invoicesMapToUpdate.values());
                        update invoicesMapToUpdate.values();
                    }
                    
                }
            }
        }

    }

    public static void CreditMemoCallout(List<Id> CreditMemoIdList, String recieptCategory){
        List<JLPaymentCalloutHelper.JournalLineWraper> payloadRecordList;
        JLPaymentCalloutHelper.ResOutboundStatusData resWrap;
        List<JLPaymentCalloutHelper.ResponseBodyWrap> resWrapLst;
        List<Credit_Memo__c> creditMemosToUpdate = new List<Credit_Memo__c>();
        List<Transaction__c> transactionsToUpdate = new List<Transaction__c>();
        List<Exception__c> LogList= new List<Exception__c>();
        Map<id,sObject> RetrivedMap;
        if(recieptCategory=='Application' || recieptCategory=='Unapplication'){
            RetrivedMap = QueryHelper.getTransactionRecordsForCM(CreditMemoIdList); 
        }else {
            RetrivedMap = QueryHelper.getCreditMemoRecords(CreditMemoIdList);
        }

        //Map<id,Credit_Memo__c> CreditMemoMap = QueryHelper.getCreditMemoRecords(CreditMemoIdList);
        

        string paylaod;
        String responseStr;
        //system.debug('CreditMemoMap>>'+CreditMemoMap);
        
        if(RetrivedMap!=null && RetrivedMap.size()>0){
           
          if(recieptCategory=='Application' || recieptCategory=='Unapplication'){
            payloadRecordList = JLPaymentCalloutHelper.creditMemoApplyUnapplyCalloutData((List<Transaction__c>)RetrivedMap.values(), recieptCategory);
          }else {
            payloadRecordList = JLPaymentCalloutHelper.CreditMemoCalloutData((List<Credit_Memo__c>)RetrivedMap.values(),recieptCategory);//receiptCategoryParameter added by Komal S
          }
                
            
            paylaod = JSON.serialize(payloadRecordList);
            
            paylaod = paylaod.replaceAll('null', '""');
            paylaod = paylaod.replaceAll('CurrencyType', 'Currency');
            system.debug('paylaod>>'+paylaod);
            

            if(payloadRecordList!=null && payloadRecordList.size()>0){
                Map<Id, String> recordToPayload = new Map<Id, String>();
                String paylaodTemp;
                for(JLPaymentCalloutHelper.JournalLineWraper wrap : payloadRecordList){
                    paylaodTemp = JSON.serialize(wrap);
                    paylaodTemp = paylaodTemp.replaceAll('null', '""');
                    paylaodTemp = paylaodTemp.replaceAll('CurrencyType', 'Currency');
                    recordToPayload.put(wrap.RecordId, paylaodTemp);
                }
                try{
                    String authToken = (recieptCategory=='Application' || recieptCategory=='Unapplication') ? Utility.getAPI_Oracle_Token(MDT_FUSION_CREDIT_MEMO_APPLICATION_TOKEN) : Utility.getBasicAuthToken(MDT_FUSION_TOKEN_SETTING);

                    paylaod = paylaod.replaceAll('null', '""');
                    paylaod = paylaod.replaceAll('CurrencyType', 'Currency');
                    String calloutSetting = (recieptCategory=='Application' || recieptCategory=='Unapplication') ? MDT_GL_CREDIT_MEMO_APPLICATION_CALLOUT_SETTING : MDT_GL_CREDIT_MEMO_CALLOUT_SETTING;
                    httpResponse response = Utility.OutboundAuthBearerPost(calloutSetting,paylaod,authToken);
                    responseStr=Utility.getResponseString(response);
                    if(response.getStatusCode() == 200){
                        system.debug('response body>> '+response.getBody());
                       // ResOutboundStatusData resWrap = new ResOutboundStatusData();
                        resWrap = (JLPaymentCalloutHelper.ResOutboundStatusData)Json.deserialize(response.getBody(),JLPaymentCalloutHelper.ResOutboundStatusData.class);
                        system.debug('response resWrap>> '+resWrap);

                        Map<String, Object> meta = (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
                        String jsonResp = meta.get('P_JSON_RESPONSE') != null ? JSON.serialize(meta.get('P_JSON_RESPONSE')) : '';

                        if(jsonResp != '' && jsonResp != null){
                            resWrapLst = (List<JLPaymentCalloutHelper.ResponseBodyWrap>)Json.deserialize(jsonResp, List<JLPaymentCalloutHelper.ResponseBodyWrap>.class);
                            system.debug('resWrapLst>> '+resWrapLst);
                            if(!resWrapLst.isEmpty()){
                                String ResWrapStr;
                                for(JLPaymentCalloutHelper.ResponseBodyWrap respWrap1 :resWrapLst){
                                    ResWrapStr = JSON.serialize(respWrap1);
                                    Id objectId = Id.valueOf(respWrap1.record_id);
                                    Schema.SObjectType sobjectType = objectId.getSObjectType();
                                    String sobjectName = sobjectType.getDescribe().getName();
                                    system.debug('sobjectName>> '+sobjectName);
                                    system.Debug('RN respWrap1 ==>'+respWrap1);

                                    if(sobjectName == 'Credit_Memo__c'){
                                        Credit_Memo__c creditMemoRec = new Credit_Memo__c();
                                        creditMemoRec.Id = respWrap1.record_id;
                                        if(respWrap1.paas_id != null && String.valueOf(respWrap1.paas_id) != '-1'){
                                            if(recieptCategory == 'Reversal') { //Added by Komal S
                                                 creditMemoRec.OIC_Reversal_Paas_Id__c = respWrap1.paas_id ;
                                            }
                                            else {
                                                creditMemoRec.OIC_Paas_Id__c = respWrap1.paas_id ;
                                            }
                                        }
                                        //creditMemoRec.OIC_Paas_Id__c = respWrap1.paas_id !='-1'? respWrap1.paas_id:'';
                                        if(recieptCategory == 'Reversal') {
                                            creditMemoRec.Reversal_Response_Message__c = respWrap1.message;
                                        }
                                        else {
                                            creditMemoRec.Response_Message__c = respWrap1.message;
                                        }
                                        creditMemosToUpdate.add(creditMemoRec);
                                        //LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'CreditMemoCallout','Success', false));
                                        //LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, ResWrapStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'CreditMemoCallout','Success', false));
                                        LogList.add(Logger.createIntegrationLog('INTEGRATION', recordToPayload.get(respWrap1.record_id), ResWrapStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'CreditMemoCallout','Success', false));
                                    }

                                    if(sobjectName == 'Transaction__c'){
                                        Transaction__c transactionRec = (Transaction__c)RetrivedMap.get(respWrap1.record_id);
                                        //transactionRec.Id = resWrapLst[0].record_id;
                                        if(respWrap1.paas_id != null && String.valueOf(respWrap1.paas_id) != '-1'){
                                            transactionRec.OIC_Paas_Id__c = respWrap1.paas_id;
                                        }
                                        //transactionRec.OIC_Paas_Id__c = respWrap1.paas_id !='-1'? respWrap1.paas_id:'';
                                        transactionRec.Response_Message__c = respWrap1.message;
                                        transactionsToUpdate.add(transactionRec);
                                        //LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'CreditMemoCallout','Success', false));
                                        //LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, ResWrapStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'CreditMemoCallout','Success', false));
                                        LogList.add(Logger.createIntegrationLog('INTEGRATION', recordToPayload.get(respWrap1.record_id), ResWrapStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'CreditMemoCallout','Success', false));
                                    }
                                    
                                }
                            }
                            else{
                                LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', null,  'JLPaymentCalloutService', 'CreditMemoCallout','Success', false));
                   
                            }
                            
                        }else {
                            LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', null,  'JLPaymentCalloutService', 'CreditMemoCallout','Success', false));
                        }
                   
                    }
                    else{
                        system.debug('Response>>'+response);
                        LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout Exception', payloadRecordList[0].RecordId,  'JLPaymentCalloutService', 'CreditMemoCallout','Failure', false));
                        
                    }

                }catch(exception ex){
                    system.debug('ex>>'+ex.getmessage());
                    LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
                }finally {
                    system.debug('LogList>>'+LogList);
                    insert LogList;
                    if(!creditMemosToUpdate.isEmpty()){
                        system.debug('creditMemosToUpdate>>'+creditMemosToUpdate);
                        update creditMemosToUpdate;
                    }
                    if(!transactionsToUpdate.isEmpty()){
                        system.debug('CM transactionsToUpdate>>'+transactionsToUpdate);
                        update transactionsToUpdate;
                    }
                }
            
            }
        }
    }   

    
    public static void DebitMemoCallout(List<Id> DebitMemoIdList,String category){
        System.debug('RN inside DebitMemoCallout');
        List<JLPaymentCalloutHelper.JournalLineWraper> payloadRecordList;
        JLPaymentCalloutHelper.ResOutboundStatusData resWrap;
        List<JLPaymentCalloutHelper.ResponseBodyWrap> resWrapLst;
        List<Debit_Memo__c> debitMemosToUpdate = new List<Debit_Memo__c>();
        List<Exception__c> LogList= new List<Exception__c>();
        Map<Id, Debit_Memo__c> DebitMemoMap = QueryHelper.getDebitMemoRecords(DebitMemoIdList);
        string paylaod;
        String responseStr;
        system.debug('DebitMemoMap>>'+DebitMemoMap);
        
        if(DebitMemoMap !=null && DebitMemoMap.size()>0){
           payloadRecordList = JLPaymentCalloutHelper.DebitMemoCalloutData(DebitMemoMap.values(),category);
            
            paylaod = JSON.serialize(payloadRecordList);
            system.debug('paylaod>>'+paylaod);

            if(payloadRecordList!=null && payloadRecordList.size()>0){
                Map<Id, String> recordToPayload = new Map<Id, String>();
                for(JLPaymentCalloutHelper.JournalLineWraper wrap : payloadRecordList){
                    recordToPayload.put(wrap.RecordId, JSON.serialize(wrap));
                }
                try{
                    String authToken = Utility.getBasicAuthToken(MDT_FUSION_TOKEN_SETTING);

                    paylaod = paylaod.replaceAll('null', '""');
                    paylaod = paylaod.replaceAll('CurrencyType', 'Currency');

                    httpResponse response = Utility.OutboundAuthBearerPost(MDT_GL_DEBIT_MEMO_CALLOUT_SETTING,paylaod,authToken);
                    responseStr=Utility.getResponseString(response);
                    if(response.getStatusCode() == 200){
                        system.debug('response body>> '+response.getBody());
                        resWrap = (JLPaymentCalloutHelper.ResOutboundStatusData)Json.deserialize(response.getBody(),JLPaymentCalloutHelper.ResOutboundStatusData.class);
                        system.debug('response resWrap>> '+resWrap);

                        Map<String, Object> meta = (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
                        String jsonResp = meta.get('P_JSON_RESPONSE') != null ? JSON.serialize(meta.get('P_JSON_RESPONSE')) : '';

                        if(jsonResp != '' && jsonResp != null){
                            resWrapLst = (List<JLPaymentCalloutHelper.ResponseBodyWrap>)Json.deserialize(jsonResp, List<JLPaymentCalloutHelper.ResponseBodyWrap>.class);
                            system.debug('resWrapLst>> '+resWrapLst);
                            if(!resWrapLst.isEmpty()){
                                String ResWrapStr;
                                for(JLPaymentCalloutHelper.ResponseBodyWrap respWrap1 :resWrapLst){
                                    ResWrapStr = JSON.serialize(respWrap1);
                                    system.Debug('RN respWrap1 ==>'+respWrap1);
                                    Debit_Memo__c debitMemoRec = new Debit_Memo__c();
                                    debitMemoRec.Id = respWrap1.record_id;
                                    if(respWrap1.paas_id != null && String.valueOf(respWrap1.paas_id) != '-1'){
                                        if(category == 'Reversal') { //Added by Komal S for debit memo reversal
                                            debitMemoRec.OIC_Reversal_Paas_Id__c = respWrap1.paas_id;
                                        }
                                        else {
                                            debitMemoRec.OIC_Paas_Id__c = respWrap1.paas_id;
                                        }
                                        
                                    }
                                    //debitMemoRec.OIC_Paas_Id__c = respWrap1.paas_id;
                                    if(category == 'Reversal') {
                                        debitMemoRec.Reversal_Response_Message__c = respWrap1.message;
                                    }
                                    else {
                                        debitMemoRec.Response_Message__c = respWrap1.message;
                                    }
                                    debitMemosToUpdate.add(debitMemoRec);
                                    //LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'DebitMemoCallout','Success', false));
                                    //LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, ResWrapStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'DebitMemoCallout','Success', false));
                                    LogList.add(Logger.createIntegrationLog('INTEGRATION', recordToPayload.get(respWrap1.record_id), ResWrapStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'DebitMemoCallout','Success', false));
                                }
                            }
                            
                        }else{
                            LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', null,  'JLPaymentCalloutService', 'DebitMemoCallout','Success', false));
                        }
                    }
                    else{
                        system.debug('Response>>'+response);
                        LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout Exception', payloadRecordList[0].RecordId,  'JLPaymentCalloutService', 'DebitMemoCallout','Failure', false));
                    }

                }catch(exception ex){
                    system.debug('ex>>'+ex.getmessage());
                    LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
                }finally {
                    system.debug('LogList>>'+LogList);
                    insert LogList;
                    if(!debitMemosToUpdate.isEmpty()){
                        system.debug('debitMemosToUpdate>>'+debitMemosToUpdate);
                        update debitMemosToUpdate;
                    }
                    
                }
            
            }
        }
    }

    public static void RecieptCallout(List<Id> objIdList,String recieptCategory){
        List<JLPaymentCalloutHelper.JournalLineWraper> payloadRecordList;
        JLPaymentCalloutHelper.ResOutboundStatusData resWrap;
        List<JLPaymentCalloutHelper.ResponseBodyWrap> resWrapLst;
        List<Receipt__C> receiptsToUpdate = new List<Receipt__C>();
        List<Transaction__c> transactionsToUpdate = new List<Transaction__c>();
        List<Exception__c> LogList= new List<Exception__c>();
        Map<id,sObject> RetrivedMap;
        
        if(recieptCategory=='unidentified' || recieptCategory=='Identified' || recieptCategory =='ReversalUnidentified' || recieptCategory =='ReversalIdentified')
            RetrivedMap = QueryHelper.getRecieptRecords(objIdList); 
        else
            RetrivedMap = QueryHelper.getTransactionRecords(objIdList); 
        
        system.debug('RetrivedMap>>'+RetrivedMap);
        string paylaod;
        String responseStr;

        if(RetrivedMap!=null && RetrivedMap.size()>0){
            if(recieptCategory=='unidentified' || recieptCategory=='Identified' || recieptCategory =='ReversalUnidentified' || recieptCategory =='ReversalIdentified')
                payloadRecordList = JLPaymentCalloutHelper.RecieptCalloutData((List<Receipt__c>)RetrivedMap.values(),recieptCategory);
            else if(recieptCategory=='Application' || recieptCategory=='Unapplication')
                payloadRecordList = JLPaymentCalloutHelper.RecieptApplyUnapplyCalloutData((List<Transaction__c>)RetrivedMap.values(),recieptCategory);
            
            paylaod = JSON.serialize(payloadRecordList);
            system.debug('paylaod>>'+paylaod);

            if(payloadRecordList!=null && payloadRecordList.size()>0){
                try{
                    String authToken = (recieptCategory=='Application' || recieptCategory=='Unapplication') ? Utility.getAPI_Oracle_Token(MDT_FUSION_RECEIPT_APPLICATION_TOKEN ) : Utility.getBasicAuthToken(MDT_FUSION_TOKEN_SETTING);
                    
                    paylaod = paylaod.replaceAll('null', '""');
                    paylaod = paylaod.replaceAll('CurrencyType', 'Currency');
                    String calloutSetting = (recieptCategory=='Application' || recieptCategory=='Unapplication') ? MDT_GL_RECIEPT_APPLICATION_CALLOUT_SETTING : MDT_GL_RECIEPT_CALLOUT_SETTING;
                    httpResponse response = Utility.OutboundAuthBearerPost(calloutSetting,paylaod,authToken);
                    responseStr=Utility.getResponseString(response);
                    if(response.getStatusCode() == 200){
                        system.debug('response body>> '+response.getBody());

                        resWrap = (JLPaymentCalloutHelper.ResOutboundStatusData)Json.deserialize(response.getBody(),JLPaymentCalloutHelper.ResOutboundStatusData.class);
                        system.debug('response resWrap>> '+resWrap);

                        Map<String, Object> meta = (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
                        String jsonResp = meta.get('P_JSON_RESPONSE') != null ? JSON.serialize(meta.get('P_JSON_RESPONSE')) : '';

                        if(jsonResp != '' && jsonResp != null){
                            resWrapLst = (List<JLPaymentCalloutHelper.ResponseBodyWrap>)Json.deserialize(jsonResp, List<JLPaymentCalloutHelper.ResponseBodyWrap>.class);
                            system.debug('resWrapLst>> '+resWrapLst);
                            
                            if(!resWrapLst.isEmpty()){
                                String ResWrapStr;
                                for(JLPaymentCalloutHelper.ResponseBodyWrap resWrap1 : resWrapLst){
                                    ResWrapStr = JSON.serialize(resWrap1);
                                    Id objectId = Id.valueOf(resWrap1.record_id);
                                    Schema.SObjectType sobjectType = objectId.getSObjectType();
                                    String sobjectName = sobjectType.getDescribe().getName();
                                    system.debug('sobjectName>> '+sobjectName);
                                    system.debug('RetrivedMap Object>> '+RetrivedMap.get(resWrap1.record_id));
                                    
                                    if(sobjectName == 'Receipt__c'){
                                        Receipt__c receiptRec = (Receipt__c)RetrivedMap.get(resWrap1.record_id);
                                        if(recieptCategory =='ReversalUnidentified' || recieptCategory =='ReversalIdentified') {
                                            if(resWrap1.paas_id != null && String.valueOf(resWrap1.paas_id) != '-1'){
                                                receiptRec.Receipt_Reversal_OIC_Paas_Id__c = resWrap1.paas_id;
                                            }
                                            receiptRec.Receipt_Reversal_Response_Message__c = resWrap1.message;
                                        }
                                        else if(recieptCategory=='unidentified'){
                                            if(resWrap1.paas_id != null && String.valueOf(resWrap1.paas_id) != '-1'){
                                                receiptRec.UnIdentifed_OIC_Paas_Id__c = resWrap1.paas_id;
                                            }
                                            receiptRec.Response_Message__c = resWrap1.message;
                                        }
                                        else {
                                            if(resWrap1.paas_id != null && String.valueOf(resWrap1.paas_id) != '-1'){
                                                receiptRec.OIC_Paas_Id__c = resWrap1.paas_id;
                                            }
                                            receiptRec.Response_Message__c = resWrap1.message;
                                        }
                                        receiptsToUpdate.add(receiptRec);
                                        
                                    }

                                    if(sobjectName == 'Transaction__c'){
                                        Transaction__c transactionRec = (Transaction__c)RetrivedMap.get(resWrap1.record_id);
                                        //transactionRec.Id = resWrapLst[0].record_id;
                                        if(resWrap1.paas_id != null && String.valueOf(resWrap1.paas_id) != '-1'){
                                            transactionRec.OIC_Paas_Id__c = resWrap1.paas_id;
                                        }
                                        transactionRec.Response_Message__c = resWrap1.message;
                                        transactionsToUpdate.add(transactionRec);
                                    }
                                    LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, ResWrapStr,recieptCategory+' Integration Callout', objectId,  'JLPaymentCalloutService', 'RecieptCallout','Success', false));
                      

                                }

                              //  ===================
                                /*
                                Id objectId = Id.valueOf(resWrapLst[0].record_id);
                                Schema.SObjectType sobjectType = objectId.getSObjectType();
                                String sobjectName = sobjectType.getDescribe().getName();
                                system.debug('sobjectName>> '+sobjectName);
                                system.debug('RetrivedMap Object>> '+RetrivedMap.get(resWrapLst[0].record_id));

                                if(sobjectName == 'Receipt__c'){
                                    Receipt__c receiptRec = (Receipt__c)RetrivedMap.get(resWrapLst[0].record_id);
                                    if(receiptRec.Is_Receipt_Reversed__c == true){
                                        if(resWrapLst[0].paas_id != null && String.valueOf(resWrapLst[0].paas_id) != '-1'){
                                            receiptRec.Receipt_Reversal_OIC_Paas_Id__c = resWrapLst[0].paas_id;
                                        }
                                        receiptRec.Receipt_Reversal_Response_Message__c = resWrapLst[0].message;
                                    }
                                    else if(receiptRec.Unidentified__c){
                                        if(resWrapLst[0].paas_id != null && String.valueOf(resWrapLst[0].paas_id) != '-1'){
                                            receiptRec.UnIdentifed_OIC_Paas_Id__c = resWrapLst[0].paas_id;
                                        }
                                        receiptRec.Response_Message__c = resWrapLst[0].message;
                                    }
                                    else {
                                        if(resWrapLst[0].paas_id != null && String.valueOf(resWrapLst[0].paas_id) != '-1'){
                                            receiptRec.OIC_Paas_Id__c = resWrapLst[0].paas_id;
                                        }
                                        receiptRec.Response_Message__c = resWrapLst[0].message;
                                    }
                                    receiptsToUpdate.add(receiptRec);
                                    
                                }
                                if(sobjectName == 'Transaction__c'){
                                    Transaction__c transactionRec = (Transaction__c)RetrivedMap.get(resWrapLst[0].record_id);
                                    //transactionRec.Id = resWrapLst[0].record_id;
                                    if(resWrapLst[0].paas_id != null && String.valueOf(resWrapLst[0].paas_id) != '-1'){
                                        transactionRec.OIC_Paas_Id__c = resWrapLst[0].paas_id;
                                    }
                                    transactionRec.Response_Message__c = resWrapLst[0].message;
                                    transactionsToUpdate.add(transactionRec);
                                }

                                */
                            }
                            
                        }
                   
                        LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,recieptCategory+' Integration Callout', payloadRecordList[0].RecordId,  'JLPaymentCalloutService', 'RecieptCallout','Success', false));
                      
                    }
                    else{
                        system.debug('Response>>'+response);
                        LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,recieptCategory +' Integration Callout Exception', payloadRecordList[0].RecordId,  'JLPaymentCalloutService', 'RecieptCallout','Failure', false));
                        
                    }

                }catch(exception ex){
                    system.debug('ex>>'+ex.getmessage());
                    LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
                }finally {
                    system.debug('LogList>>'+LogList);
                    insert LogList;
                    if(!receiptsToUpdate.isEmpty()){
                        system.debug('receiptsToUpdate>>'+receiptsToUpdate);
                        update receiptsToUpdate;
                    }
                    if(!transactionsToUpdate.isEmpty()){
                        system.debug('transactionsToUpdate>>'+transactionsToUpdate);
                        update transactionsToUpdate;
                    }
                }
            
            }
        }
    }   
    
    public static void MerchantSettlementCallout(List<Id> merchantSettlementList) {


        List<JLPaymentCalloutHelper.JournalLineWraper> payloadRecordList;
        JLPaymentCalloutHelper.ResOutboundStatusData resWrap;
        List<JLPaymentCalloutHelper.ResponseBodyWrap> resWrapLst;
        map<id,Merchant_Settlement__c> merchantStatementMapToUpdate = new Map<Id,Merchant_Settlement__c>();
        List<Exception__c> LogList= new List<Exception__c>();

        Map<id,Merchant_Settlement__c> MerchantStatementMap = QueryHelper.getMerchantStatementRecords(merchantSettlementList);
        string paylaod;
        String responseStr;
        system.debug('MerchantStatementMap>>'+MerchantStatementMap);        
        if(MerchantStatementMap!=null && MerchantStatementMap.size()>0){
            payloadRecordList = JLPaymentCalloutHelper.merchantSettlementCallout(MerchantStatementMap.values());
            
            paylaod = JSON.serialize(payloadRecordList);
            system.debug('paylaod>>'+paylaod);

            if(payloadRecordList!=null && payloadRecordList.size()>0){
                Map<Id, String> recordToPayload = new Map<Id, String>();
                for(JLPaymentCalloutHelper.JournalLineWraper wrap : payloadRecordList){
                    recordToPayload.put(wrap.RecordId, JSON.serialize(wrap));
                }
                try{
                    String authToken = Utility.getBasicAuthToken(MDT_FUSION_TOKEN_SETTING);

                    paylaod = paylaod.replaceAll('null', '""');
                    paylaod = paylaod.replaceAll('CurrencyType', 'Currency');

                    httpResponse response = Utility.OutboundAuthBearerPost(MDT_GL_MERCHANT_SETTLEMENT_CALLOUT_SETTING,paylaod,authToken);
                    responseStr=Utility.getResponseString(response);
                    if(response.getStatusCode() == 200){
                        system.debug('response body>> '+response.getBody());
                        resWrap = (JLPaymentCalloutHelper.ResOutboundStatusData)Json.deserialize(response.getBody(),JLPaymentCalloutHelper.ResOutboundStatusData.class);
                        system.debug('response resWrap>> '+resWrap);

                        Map<String, Object> meta = (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
                        String jsonResp = meta.get('P_JSON_RESPONSE') != null ? JSON.serialize(meta.get('P_JSON_RESPONSE')) : '';

                        if(jsonResp != '' && jsonResp != null){
                            resWrapLst = (List<JLPaymentCalloutHelper.ResponseBodyWrap>)Json.deserialize(jsonResp, List<JLPaymentCalloutHelper.ResponseBodyWrap>.class);
                            system.debug('resWrapLst>> '+resWrapLst);
                            if(!resWrapLst.isEmpty()){
                                String ResWrapStr;
                                for(JLPaymentCalloutHelper.ResponseBodyWrap respWrap1 :resWrapLst){
                                    system.Debug('RN respWrap1 ==>'+respWrap1);
                                    ResWrapStr = JSON.serialize(respWrap1);
                                    Merchant_Settlement__c merchantStatementRec = new Merchant_Settlement__c();
                                    merchantStatementRec.Id = respWrap1.record_id;

                                    merchantStatementMapToUpdate.put(merchantStatementRec.id,merchantStatementRec);

                                    LogList.add(Logger.createIntegrationLog('INTEGRATION', recordToPayload.get(respWrap1.record_id), ResWrapStr,'Integration Callout', respWrap1.record_id,  'JLPaymentCalloutService', 'MerchantStatementCallout','Success', false));
                                }
                            }
                            
                        }else{
                            LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', null,  'JLPaymentCalloutService', 'MerchantStatementCallout','Success', false));
                        }
                        
                    }
                    else{
                        system.debug('Response>>'+response);
                        LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout Exception', payloadRecordList[0].RecordId,  'JLPaymentCalloutService', 'MerchantStatementCallout','Failure', false));                        
                    }

                }catch(exception ex){
                    system.debug('ex>>'+ex.getmessage());
                    LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
                }finally {
                    system.debug('LogList>>'+LogList);
                    insert LogList;
                    if(!merchantStatementMapToUpdate.values().isEmpty()){
                        system.debug('merchantStatementMapToUpdate.values()>>'+merchantStatementMapToUpdate.values());
                        update merchantStatementMapToUpdate.values();
                    }
                    
                }
            }
        }
    }
  
    

}