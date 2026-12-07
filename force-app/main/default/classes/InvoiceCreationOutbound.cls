global without sharing class InvoiceCreationOutbound {
    
    static String MDT_FUSION_INVOICECREATION_TOKEN = 'ORACLE_Authorization';
    static String MDT_FUSION_INVOICECREATION_SETTING = 'APInvoiceCreationSync';
    
    @future(callout=true) // For agency and Emp
    public static void APInvoiceCreationCallout( List<Id> commPayablesIds){
        List<Exception__c> LogList= new List<Exception__c>();
        List<CommissionPayable__c> commPayablesToUpdate = new List<CommissionPayable__c>();
        try{
            Map<id,CommissionPayable__c> APInvoiceMap = QueryHelper.getCommissionPayables(commPayablesIds);
            System.debug('APInvoiceMap>> '+ APInvoiceMap);
            Map<Id, List<ContentVersion>> commDetailToContentVersion = getAttachmentsFromCommissionDetails(APInvoiceMap);
            
            List<ReqOutBoundBodyWrap> payloadRecordList = new List<ReqOutBoundBodyWrap>();
            for(CommissionPayable__c cmd: APInvoiceMap.values()){
                ReqOutBoundBodyWrap  reqObj = new ReqOutBoundBodyWrap();
                reqObj.RecordId = cmd.id ;
                reqObj.SourceSystem = 'Salesforce' ;
                reqObj.BusinessUnit = cmd.CommissionDetail__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name ;
                reqObj.Supplier = (cmd.Agency__r.Name != null) ?  cmd.Agency__r.Name : cmd.User__r.Name+'-'+cmd.User__r.Alias; // Agent number
                reqObj.OracleSupplierId = (cmd.Agency__r.OracleSupplierID__c != null) ?  cmd.Agency__r.OracleSupplierID__c : cmd.User__r.OracleSupplierID__c;
                reqObj.SFsupplierid = (cmd.Agency__c !=null ? cmd.Agency__c : cmd.User__c); //K1
                reqObj.SupplierSite = (cmd.Agency__r.OracleSupplierID__c != null) ? Label.InvoiceCreation_Broker : Label.InvoiceCreation_Staff;
                reqObj.LegalEntity = cmd.CommissionDetail__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c;
                reqObj.SalesforceInvoiceNumber = cmd.Name ;
                reqObj.InvoiceNumber = (cmd.CommissionDetail__r.Supplier_Invoice_Number__c != null) ?  cmd.CommissionDetail__r.Supplier_Invoice_Number__c : cmd.Name;
                reqObj.InvoiceAmount = cmd.Agency__c != null ? cmd.Broker_Commission_Amount_With_VAT__c.setScale(2, RoundingMode.HALF_UP) : cmd.Commission_Amount__c.setScale(2, RoundingMode.HALF_UP); //cmd.Commission_Amount__c;
                reqObj.InvoiceType = 'Standard';//cmd.CommissionDetail__r.Type__c ;
                reqObj.InvoiceCurrency = 'AED' ;
                reqObj.HeaderDescription = 'Commission Payable' ;
                
                reqObj.InvoiceDate = (cmd.CommissionDetail__r.Supplier_Invoice_Date__c != null) ?  yyyymmddDateFormat(cmd.CommissionDetail__r.Supplier_Invoice_Date__c) : yyyymmddDateFormat(cmd.CreatedDate.date());// yyyymmddDateFormat(cmd.CreatedDate.date());//yyyymmddDateFormat(cmd.CommissionDetail__r.Supplier_Invoice_Date__c);// yyyymmddDateFormat(cmd.CreatedDate.date());
                reqObj.PaymentTerms = 'Immediate' ; // Installments
                reqObj.AccountingDate = yyyymmddDateFormat(cmd.CreatedDate.date());
                reqObj.attachments = getAttachments(cmd.CommissionDetail__c, commDetailToContentVersion);
                if(cmd.CommissionDetail__r.RecordType.Name == 'Employee Commission') {
                    reqObj.PayGroup = 'Internal Commission';
                    reqObj.InvoiceGroup = 'Internal Commission';
                    reqObj.InvoiceSource = 'Internal Commission';
                }
                else if(cmd.CommissionDetail__r.RecordType.Name == 'Broker Commission') {
                    reqObj.PayGroup = 'External Commission';
                    reqObj.InvoiceGroup = 'External Commission';
                    reqObj.InvoiceSource = 'External Commission';
                }
                reqObj.lines = commissionCalloutLines(cmd);
                payloadRecordList.add(reqObj);
            }
            
            if(!payloadRecordList.isEmpty()) {
                
                String responseStr,authToken;//K1
                if(!Test.isRunningTest()) { //K1
                    authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_INVOICECREATION_TOKEN); // Added By Ghouse
                } else {
                    authToken='TestToken';
                }                     //K1
                String paylaod = JSON.serialize(payloadRecordList);
                System.debug('paylaod1:  '+paylaod);
                
                httpResponse response = Utility.OutboundAuthBearerPostForAP(MDT_FUSION_INVOICECREATION_SETTING, paylaod, authToken);
                responseStr = response.getBody();
                System.debug('responseStr >>' + responseStr);
                List<ResOutboundRespWrap> resWrapLst ;//K1
                if(response.getStatusCode() == 200) {
                    String responseStatus;                                    
                    if(response.getBody() != '' && response.getBody() != null){
                        resWrapLst = (List<ResOutboundRespWrap>)Json.deserialize(response.getBody(), List<ResOutboundRespWrap>.class);
                        system.debug('resWrapLst>> '+resWrapLst);
                        if(!resWrapLst.isEmpty()){
                            for(ResOutboundRespWrap respWrap1 :resWrapLst){
                                System.Debug('RN respWrap1 ==>' + respWrap1);
                                if(respWrap1.Status == 'SUCCESS'){
                                    responseStatus= 'SUCCESS';
                                    CommissionPayable__c commPayable = new CommissionPayable__c();
                                    commPayable.Id = respWrap1.RecordId;
                                    commPayable.Oracle_Invoice_Id__c = respWrap1.InvoiceId;
                                    commPayablesToUpdate.add(commPayable);
                                } else if(respWrap1.Status == 'ERROR' && respWrap1.ErrorReason.Contains(System.label.InvoiceAPI_Error_Description)){  //K1
                                    if(String.isNotBlank(respWrap1.InvoiceId)) { //K1
                                        responseStatus= 'SUCCESS';
                                        CommissionPayable__c commPayable = new CommissionPayable__c();
                                        commPayable.Id = respWrap1.RecordId;
                                        commPayable.Oracle_Invoice_Id__c = respWrap1.InvoiceId;
                                        commPayablesToUpdate.add(commPayable); 
                                    } else {
                                        responseStatus = 'ERROR';
                                    }          
                                } else {
                                    responseStatus= 'ERROR';
                                }
                                LogList.add(Logger.createIntegrationLog('AP Callout', paylaod, responseStr,'Integration Callout', respWrap1.RecordId,  'InvoiceCreationOutbound', 'APInvoiceCreationCallout',responseStatus, false));
                            }
                        }
                    }
                } else if(response.getStatusCode() == 400 && response.getBody() != '' && response.getBody() != null ) {  //K1
                    resWrapLst = (List<ResOutboundRespWrap>)Json.deserialize(response.getBody(), List<ResOutboundRespWrap>.class);
                    if(!resWrapLst.isEmpty()) {
                        for(ResOutboundRespWrap eachResponse :resWrapLst) {
                            // if(eachResponse.Status == 'ERROR' && eachResponse.ErrorReason.Contains(system.label.InvoiceAPI_Error_Description) && String.isNotBlank(eachResponse.InvoiceId) ){
                            //     CommissionPayable__c commPayable = new CommissionPayable__c();
                            //     commPayable.Id = eachResponse.RecordId;
                            //     commPayable.Oracle_Invoice_Id__c = eachResponse.InvoiceId;
                            //     commPayablesToUpdate.add(commPayable);
                            //     LogList.add(Logger.createIntegrationLog('AP Callout', paylaod, responseStr,'Integration Callout', eachResponse.RecordId,  'InvoiceCreationOutbound', 'APInvoiceCreationCallout',eachResponse.Status, false));
                            // } else {
                            LogList.add(Logger.createIntegrationLog('AP Callout', paylaod, responseStr,'Integration Callout Exception', payloadRecordList[0].RecordId,  'InvoiceCreationOutbound', 'APInvoiceCreationCallout','Failure', false));
                            // }
                        }
                    }
                } else {              //K1
                    system.debug('Response>>'+response);
                    LogList.add(Logger.createIntegrationLog('AP Callout', paylaod, responseStr,'Integration Callout Exception', payloadRecordList[0].RecordId,  'InvoiceCreationOutbound', 'APInvoiceCreationCallout','Failure', false));
                }
            }
        }catch(exception ex){
            System.debug('ex>>'+ ex.getmessage());
            LogList.add(Logger.createExceptionLog('AP Callout Exception', ex,'Integration Exception',null));
        } finally {
            INSERT LogList;
            if(!commPayablesToUpdate.isEmpty()){
                UPDATE commPayablesToUpdate;
            }
        }
        
    }
    
    public static List<ReqOutBoundBodyWrapLine> commissionCalloutLines(CommissionPayable__c cmd){
        
        List<ReqOutBoundBodyWrapLine> lineList = new List<ReqOutBoundBodyWrapLine>();
        ReqOutBoundBodyWrapLine line = new ReqOutBoundBodyWrapLine();
        line.Attribute1  = cmd.Id;
        line.Attribute2  = cmd.Name;
        line.Attribute3  = (cmd.Agency__c != null) ?  'External brokers' : 'Employees';        
        line.Attribute4  = cmd.CommissionDetail__r.Sales_Booking__r.Project__r.Project_Code__c;
        line.Attribute5  = cmd.CommissionDetail__r.Customer_Unit__r.Name;
        line.Attribute6  = cmd.CommissionDetail__r.Customer_Unit__r.Account__r.name ;
        line.Attribute7  = '';
        line.Attribute8  = '';
        line.SupplierId  = (cmd.Agency__r.OracleSupplierID__c != null) ?  cmd.Agency__r.OracleSupplierID__c : cmd.User__r.OracleSupplierID__c;
        line.LineAmount = cmd.Commission_Amount__c.setScale(2, RoundingMode.HALF_UP);//cmd.Commission_Amount__c;
        if(cmd.Agency__r.OracleSupplierID__c != null) line.TaxClassificationCodes = cmd.Tax_Classification_Codes__c;
        line.LineDescription = '';
        line.CdNumber = cmd?.CommissionDetail__r?.Name;
        lineList.add(line);
        return lineList;
        
    }
    
    // Added by Rohit
    public static List<ReqAttachments> getAttachments(Id commDetailId, Map<Id, List<ContentVersion>> commDetailToContentVersion){
        List<ReqAttachments> attachments = new List<ReqAttachments>();
        ReqAttachments attachmentWrap = new ReqAttachments();
        if( commDetailToContentVersion != null && commDetailToContentVersion.containsKey(commDetailId)){
            List<ContentVersion> contentVerison = commDetailToContentVersion.get(commDetailId);
            attachmentWrap.FileName = contentVerison[0].Title + '.' + contentVerison[0].FileType;
            String fileBody = EncodingUtil.base64Encode(contentVerison[0].VersionData);
            attachmentWrap.FileContents  = fileBody; 
            attachments.add(attachmentWrap);
        }
        return attachments;
    }
    
    // Added by Rohit
    public static Map<Id, List<ContentVersion>> getAttachmentsFromCommissionDetails(Map<Id, CommissionPayable__c> APInvoiceMap){
        List<Id> commDetailIds = new List<Id>();
        system.debug('getAttachmentsFromCommissionDetails APInvoiceMap>> '+APInvoiceMap);
        Map<Id, Id> contentDocIdToCommDetail = new Map<Id, Id>();
        for(CommissionPayable__c commPayable : APInvoiceMap.values()){
            if(commPayable.CommissionDetail__c != null){
                commDetailIds.add(commPayable.CommissionDetail__c);
            }
        }
        
        List<ContentDocumentLink> docList = [SELECT LinkedEntityId, ContentDocumentId, ContentDocument.CreatedDate, ContentDocument.Title, ContentDocument.ContentSize, ContentDocument.FileType 
                                             FROM ContentDocumentLink  
                                             WHERE LinkedEntityId  IN :commDetailIds];
        
        List<Id> lstDocIdsToFetchContentVersions = new List<Id>();
        if(!docList.isEmpty()){
            for(ContentDocumentLink contentDoc : docList){
                lstDocIdsToFetchContentVersions.add(contentDoc.ContentDocumentId);
                contentDocIdToCommDetail.put(contentDoc.ContentDocumentId, contentDoc.LinkedEntityId);
            }
        }
        
        Map<Id, List<ContentVersion>> commDetailToContentVersion = new Map<Id, List<ContentVersion>>();
        if(lstDocIdsToFetchContentVersions.size()>0){    
            List<ContentVersion> cvList = [SELECT Title, Id, ContentDocumentId, IsLatest, ContentDocument.Title, VersionData, Document_Type__c, FileType,
                                           ContentDocument.CreatedDate FROM ContentVersion WHERE ContentDocumentId IN: lstDocIdsToFetchContentVersions 
                                           AND IsLatest = true  AND Document_Type__c IN:Constants.INVOICEAPI_DOCUMENTTYPES ORDER BY ContentDocument.CreatedDate DESC];  //K1
            for(ContentVersion cv : cvList){
                List<ContentVersion> lstContentVersion = new List<ContentVersion>();
                if(contentDocIdToCommDetail.containsKey(cv.ContentDocumentId)){
                    Id linkedRecId = contentDocIdToCommDetail.get(cv.ContentDocumentId);
                    if(!commDetailToContentVersion.containsKey(linkedRecId)){
                        commDetailToContentVersion.put(linkedRecId,new List<ContentVersion>{cv});
                        
                    }
                    
                }
            }
        }
        return commDetailToContentVersion;
    }
    
    /*
public static void APRefundSyncCallout(List<String> caseIds) {
APInvoiceCalloutFromSRdetails(caseIds);
}*/
    // added by Ravi -> for callinng AP Invoice with SR Details!  Example: Refund
    @future(callout=true)
    public static void APInvoiceCalloutFromSRdetails(List<String> caseIds) {
        List<Exception__c> LogList = new List<Exception__c>();
        List<Case> caseToUpdate = new List<Case>();
        try {
            
            Map<id,Case> srCaseMap = QueryHelper.getServiceRequestRecords(caseIds);
            List<ReqOutBoundBodyWrap> payloadRecordList = new List<ReqOutBoundBodyWrap>();
            
            id caseId ;
            
            for (Case cs : srCaseMap.values()) {
                
                String businessUnitValue = cs.Existing_Customer_Unit__c != null ? 
                    cs.Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name :
                cs.EOI__r.Project__r.Operating_Unit__r.Name;
                String legalEntityValue = cs.Existing_Customer_Unit__c != null ? 
                    cs.Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c :
                cs.EOI__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c;
                ReqOutBoundBodyWrap  reqObj = new ReqOutBoundBodyWrap();
                caseId = cs.id ;
                reqObj.RecordId = cs.id ;
                reqObj.SourceSystem = 'Salesforce' ;
                reqObj.BusinessUnit = !String.isBlank(businessUnitValue) ? businessUnitValue : '';
                reqObj.Supplier = cs.Account.Name ; // Agent number
                reqObj.OracleSupplierId = cs.Account.OracleSupplierID__c;//(cmd.Agency__r.OracleSupplierID__c != null) ?  cmd.Agency__r.OracleSupplierID__c : cmd.User__r.OracleSupplierID__c;
                reqObj.SupplierSite = 'Customer Refund';
                reqObj.SFsupplierid = cs.AccountId;
                // if(cs.Account.Country__c=='United Arab Emirates'){
                //     reqObj.SupplierSite = cs.Account.City__c!=null?cs.Account.City__c:'Dubai';//acc.City__c;
                // } else {
                //     reqObj.SupplierSite = cs.Account.City__c!=null?cs.Account.City__c: cs.Account.Country__c;
                // }
                reqObj.LegalEntity = !String.isBlank(legalEntityValue) ? legalEntityValue : '';
                reqObj.SalesforceInvoiceNumber = cs.CaseNumber;
                reqObj.InvoiceNumber = cs.CaseNumber ;
                reqObj.InvoiceAmount = cs.Refund_Amount__c.setScale(2, RoundingMode.HALF_UP);
                reqObj.InvoiceType = 'Standard';//'Customer Refunds' ;
                reqObj.InvoiceCurrency = 'AED' ;
                reqObj.HeaderDescription = 'Customer Refunds' ;
                reqObj.InvoiceDate = yyyymmddDateFormat(cs.CreatedDate.date());
                reqObj.PaymentTerms = 'Immediate' ;
                reqObj.AccountingDate = yyyymmddDateFormat(cs.CreatedDate.date());
                reqObj.PayGroup = 'Customer Refund';
                reqObj.InvoiceGroup = 'Customer Refund';
                reqObj.InvoiceSource = 'Customer Refunds';
                
                //  reqObj.attachments= new list<ReqAttachments>{new ReqAttachments()};
                //reqObj.attachments = getAttachments(cmd.CommissionDetail__c, commDetailToContentVersion);
                
                reqObj.lines = APInvoiceCalloutFromSRdetailLines(cs);
                
                payloadRecordList.add(reqObj);
            }
            
            if(!payloadRecordList.isEmpty()){
                
                String responseStr;
                String authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_INVOICECREATION_TOKEN);
                string paylaod = JSON.serialize(payloadRecordList);
                paylaod = paylaod.replaceAll('null', '""');
                paylaod = paylaod.replaceAll('(?i),?"attachments":""', '');
                
                httpResponse response = Utility.OutboundAuthBearerPost(MDT_FUSION_INVOICECREATION_SETTING,paylaod,authToken);
                //system.debug('response body>> '+);
                responseStr = response.getBody();
                system.debug('response responseStr>> '+responseStr);
                
                if(response.getStatusCode() == 200){
                    List<ResOutboundRespWrap> resWrapLst ;
                    if(response.getBody() != '' && response.getBody() != null){
                        resWrapLst = (List<ResOutboundRespWrap>)Json.deserialize(response.getBody(), List<ResOutboundRespWrap>.class);
                        system.debug('resWrapLst>> '+resWrapLst);
                        if(!resWrapLst.isEmpty()){
                            for(ResOutboundRespWrap respWrap1 :resWrapLst){
                                system.Debug('RN respWrap1 ==>'+respWrap1);
                                if(respWrap1.Status == 'SUCCESS'){
                                    Case cs = new Case();
                                    cs.Id = respWrap1.RecordId;
                                    cs.Oracle_Invoice_Id__c = respWrap1.InvoiceId;
                                    caseToUpdate.add(cs);
                                }
                                
                                LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', (caseId),  'InvoiceCreationOutbound', 'APInvoiceCalloutFromSRdetails',respWrap1.Status, false));
                            }
                        }                        
                    }
                    
                }
                else{
                    system.debug('Response>>'+response);
                    LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout Exception', payloadRecordList[0].RecordId,  'InvoiceCreationOutbound', 'APInvoiceCreationCallout','Failure', false));
                }
            }
            
        }catch(exception ex){
            system.debug('ex>>'+ex.getmessage());
            LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
        }finally {
            system.debug('LogList>>'+LogList);
            insert LogList;
            if(!caseToUpdate.isEmpty()){
                system.debug('caseToUpdate>>'+caseToUpdate);
                update caseToUpdate;
            }
        }
        
    }
    // Added by Vikas - 24/02/2026 - Start
    @future(callout=true)
    public static void APInvoiceCallout(List<String> invoiceIds) {
        List<Exception__c> LogList = new List<Exception__c>();
        List<AP_Invoice__c> invoicesToUpdate = new List<AP_Invoice__c>();
        try {
            
            Map<id,AP_Invoice__c> apInvoiceMap = QueryHelper.getAPInvoiceRecords(invoiceIds);
            List<ReqOutBoundBodyWrap> payloadRecordList = new List<ReqOutBoundBodyWrap>();
            
            id recordId ;
            
            for (AP_Invoice__c apInv : apInvoiceMap.values()) {
                ReqOutBoundBodyWrap  reqObj = new ReqOutBoundBodyWrap();
                recordId = apInv.Id;
                reqObj.RecordId = apInv.Id;
                reqObj.SourceSystem = 'Salesforce' ;
                reqObj.BusinessUnit = !String.isBlank(apInv.Business_Unit__c) ? apInv.Business_Unit__c : '';
                reqObj.Supplier = apInv.Account__r?.Name; // Agent number
                reqObj.OracleSupplierId = apInv.Account__r?.OracleSupplierID__c;//(cmd.Agency__r.OracleSupplierID__c != null) ?  cmd.Agency__r.OracleSupplierID__c : cmd.User__r.OracleSupplierID__c;
                reqObj.SupplierSite = 'Customer Refund';
                reqObj.SFsupplierid = apInv.Account__c;
                reqObj.LegalEntity = !String.isBlank(apInv.Legal_Entity__c) ? apInv.Legal_Entity__c : '';
                reqObj.SalesforceInvoiceNumber = apInv.Name;
                reqObj.InvoiceNumber = apInv.Name;
                reqObj.InvoiceAmount = apInv.Refund_Amount__c?.setScale(2, RoundingMode.HALF_UP);
                reqObj.InvoiceType = 'Standard';//'Customer Refunds' ;
                reqObj.InvoiceCurrency = 'AED' ;
                reqObj.HeaderDescription = 'Customer Refunds' ;
                reqObj.InvoiceDate = yyyymmddDateFormat(apInv.Billing_Date__c);
                reqObj.PaymentTerms = 'Immediate' ;
                reqObj.AccountingDate = yyyymmddDateFormat(apInv.GL_Date__c);
                reqObj.PayGroup = 'Customer Refund';
                reqObj.InvoiceGroup = 'Customer Refund';
                reqObj.InvoiceSource = 'Customer Refunds';
                
                //  reqObj.attachments= new list<ReqAttachments>{new ReqAttachments()};
                //reqObj.attachments = getAttachments(cmd.CommissionDetail__c, commDetailToContentVersion);
                
                reqObj.lines = APInvoiceCalloutLines(apInv);
                
                payloadRecordList.add(reqObj);
            }
            
            if(!payloadRecordList.isEmpty()){
                
                String responseStr;
                String authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_INVOICECREATION_TOKEN);
                string paylaod = JSON.serialize(payloadRecordList);
                paylaod = paylaod.replaceAll('null', '""');
                paylaod = paylaod.replaceAll('(?i),?"attachments":""', '');
                system.debug('paylaod>> '+paylaod);
                httpResponse response = Utility.OutboundAuthBearerPost(MDT_FUSION_INVOICECREATION_SETTING,paylaod,authToken);
                //system.debug('response body>> '+);
                responseStr = response.getBody();
                System.debug('Response Status Code: ' + response.getStatusCode());
                System.debug('Response Headers: ' + response.getHeader('Content-Type'));
                System.debug('Response Body: ' + response.getBody());
                
                system.debug('response responseStr>> '+responseStr);
                
                if(response.getStatusCode() == 200){
                    List<ResOutboundRespWrap> resWrapLst ;
                    if(response.getBody() != '' && response.getBody() != null){
                        resWrapLst = (List<ResOutboundRespWrap>)Json.deserialize(response.getBody(), List<ResOutboundRespWrap>.class);
                        system.debug('resWrapLst>> '+resWrapLst);
                        if(!resWrapLst.isEmpty()){
                            for(ResOutboundRespWrap respWrap1 :resWrapLst){
                                system.Debug('RN respWrap1 ==>'+respWrap1);
                                system.Debug('respWrap1.Status ==>'+respWrap1.Status);
                                if(respWrap1.Status == 'SUCCESS'){
                                    AP_Invoice__c apInv = new AP_Invoice__c();
                                    apInv.Id = respWrap1.RecordId;
                                    apInv.Oracle_Invoice_Id__c = respWrap1.InvoiceId;
                                    invoicesToUpdate.add(apInv);
                                }
                                
                                LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', (recordId),  'InvoiceCreationOutbound', 'APInvoiceCallout',respWrap1.Status, false));
                            }
                        }                        
                    }
                    
                }
                else{
                    system.debug('Response>>'+response);
                    LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout Exception', payloadRecordList[0].RecordId,  'InvoiceCreationOutbound', 'APInvoiceCreationCallout','Failure', false));
                }
            }
            
        }catch(exception ex){
            system.debug('ex>>'+ex.getmessage());
            LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
        }finally {
            system.debug('LogList>>'+LogList);
            insert LogList;
            if(!invoicesToUpdate.isEmpty()){
                system.debug('invoicesToUpdate>>'+invoicesToUpdate);
                update invoicesToUpdate;
            }
        }
        
    }
    // Added by Vikas - 24/02/2026 - End
    public static List<ReqOutBoundBodyWrapLine> APInvoiceCalloutFromSRdetailLines(Case cs){
        String projectCodeValue = cs.Existing_Customer_Unit__r != null ?
            cs.Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Project_Code__c :
        cs.EOI__r.Project__r.Project_Code__c;
        String nameValue        = cs.Existing_Customer_Unit__c != null ? cs.Existing_Customer_Unit__r.Name : cs.EOI__r.Name;
        List<ReqOutBoundBodyWrapLine> lineList = new List<ReqOutBoundBodyWrapLine>();
        ReqOutBoundBodyWrapLine line = new ReqOutBoundBodyWrapLine();
        //line.LineNumber = 1;
        line.Attribute1  = cs.Id;
        line.Attribute2  = cs.CaseNumber;
        line.Attribute3  = 'Customer Refunds';
        line.Attribute4  = projectCodeValue;
        line.Attribute5  = nameValue;
        line.Attribute6  = cs.Account.Name; //
        line.Attribute7  = cs.CaseNumber;
        line.Attribute8  = cs.Receipt__r.Name;
        line.SupplierId  = cs.Account.OracleSupplierID__c ;
        line.LineAmount = cs.Refund_Amount__c.setScale(2, RoundingMode.HALF_UP);
        if(cs.Tax_Classification_Code__c!=null)
            line.TaxClassificationCodes = cs.Tax_Classification_Code__c;//'AE_ZERO';
        line.LineDescription = '';
        
        lineList.add(line);
        return lineList;
        
    }
    
    @future(callout=true)
    public static void APInvoiceCalloutFromFGRdetails(List<String> invoiceIds) {
        List<Exception__c> LogList = new List<Exception__c>();
        List<AP_Invoice__c> apInvoicesToUpdate = new List<AP_Invoice__c>();
        id caseId ;
        try {
            
            Map<id,AP_Invoice__c> invoiceMap = QueryHelper.getFGRRecords(invoiceIds);
            List<ReqOutBoundBodyWrap> payloadRecordList = new List<ReqOutBoundBodyWrap>();
            
            
            for (AP_Invoice__c inv : invoiceMap.values()) {
                
                String businessUnitValue = inv.Customer_Unit__c != null ? inv.Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name : 
                inv.Sales_Booking__r.Project__r.Operating_Unit__r.Name;
                
                String legalEntityValue = inv.Customer_Unit__c != null ? inv.Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c : 
                inv.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c;
                
                String projectName = inv.Customer_Unit__c != null ? inv.Customer_Unit__r.Sales_Booking__r.Project__r.Name : 
                inv.Sales_Booking__r.Project__r.Name;
                String unitName = inv.Customer_Unit__c != null ? inv.Customer_Unit__r.Name : null;
                
                caseId = inv.Id;
                ReqOutBoundBodyWrap  reqObj = new ReqOutBoundBodyWrap();
                reqObj.RecordId = inv.Id ;
                reqObj.SourceSystem = 'Salesforce' ;
                reqObj.BusinessUnit = !String.isBlank(businessUnitValue) ? businessUnitValue : '';
                reqObj.Supplier = inv.Fixed_Guaranteed_Returns__r.Account__r.Name;// Agent number
                reqObj.OracleSupplierId = inv.Fixed_Guaranteed_Returns__r.Account__r.OracleSupplierID__c;//(cmd.Agency__r.OracleSupplierID__c != null) ?  cmd.Agency__r.OracleSupplierID__c : cmd.User__r.OracleSupplierID__c;
                reqObj.SupplierSite = 'Customer FGR';
                reqObj.SFsupplierid = inv.Fixed_Guaranteed_Returns__r.Account__c;
                // if(inv.Fixed_Guaranteed_Returns__r.Account__r.Country__c=='United Arab Emirates'){
                //     reqObj.SupplierSite = inv.Fixed_Guaranteed_Returns__r.Account__r.City__c!=null?inv.Fixed_Guaranteed_Returns__r.Account__r.City__c:'Dubai';//acc.City__c;
                // } else {
                //     reqObj.SupplierSite = inv.Fixed_Guaranteed_Returns__r.Account__r.City__c!=null?inv.Fixed_Guaranteed_Returns__r.Account__r.City__c: inv.Fixed_Guaranteed_Returns__r.Account__r.Country__c;
                // }
                reqObj.LegalEntity = !String.isBlank(legalEntityValue) ? legalEntityValue : '';
                reqObj.SalesforceInvoiceNumber = inv.FGR_Payment_Schedule__r.Name + '-' + inv.Name;
                reqObj.InvoiceNumber = inv.FGR_Payment_Schedule__r.Name + '-' + inv.Name;
                reqObj.InvoiceAmount = inv.Due_Amount__c != null ? inv.Due_Amount__c.setScale(2, RoundingMode.HALF_UP) : 0;
                reqObj.InvoiceType = 'Standard';//'Customer Refunds' ;
                reqObj.InvoiceCurrency = 'AED' ;
                reqObj.HeaderDescription = 'FGR Invoices- '+projectName+'-'+ unitName+',' +' Installment number #'+inv.FGR_Payment_Schedule__r.Installment_No__c;
                reqObj.InvoiceDate = yyyymmddDateFormat(inv.Billing_Date__c);
                reqObj.PaymentTerms = 'Immediate' ;
                reqObj.AccountingDate = yyyymmddDateFormat(inv.GL_Date__c);
                reqObj.PayGroup = 'FGR Invoices';
                reqObj.InvoiceGroup = 'FGR Invoices';
                reqObj.InvoiceSource = 'FGR Invoices';
                
                
                //  reqObj.attachments= new list<ReqAttachments>{new ReqAttachments()};
                //reqObj.attachments = getAttachments(cmd.CommissionDetail__c, commDetailToContentVersion);
                
                reqObj.lines = APInvoiceCalloutFromFGRdetailLines(inv);
                
                payloadRecordList.add(reqObj);
            }
            
            if(!payloadRecordList.isEmpty()){
                
                String responseStr;
                String authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_INVOICECREATION_TOKEN);
                string paylaod = JSON.serialize(payloadRecordList);
                paylaod = paylaod.replaceAll('null', '""');
                paylaod = paylaod.replaceAll('(?i),?"attachments":""', '');
                
                httpResponse response = Utility.OutboundAuthBearerPost(MDT_FUSION_INVOICECREATION_SETTING,paylaod,authToken);
                //system.debug('response body>> '+);
                responseStr = response.getBody();
                system.debug('response responseStr>> '+responseStr);
                
                if(response.getStatusCode() == 200){
                    List<ResOutboundRespWrap> resWrapLst ;
                    if(response.getBody() != '' && response.getBody() != null){
                        resWrapLst = (List<ResOutboundRespWrap>)Json.deserialize(response.getBody(), List<ResOutboundRespWrap>.class);
                        system.debug('resWrapLst>> '+resWrapLst);
                        if(!resWrapLst.isEmpty()){
                            for(ResOutboundRespWrap respWrap1 :resWrapLst){
                                system.Debug('RN respWrap1 ==>'+respWrap1);
                                if(respWrap1.Status == 'SUCCESS'){
                                    AP_Invoice__c inv = new AP_Invoice__c(Id = respWrap1.RecordId, Oracle_Invoice_Id__c = respWrap1.InvoiceId);
                                    apInvoicesToUpdate.add(inv);
                                }
                                
                                LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', (respWrap1.RecordId),  'InvoiceCreationOutbound', 'APInvoiceCalloutFromFGRdetails',respWrap1.Status, false));
                            }
                        }                        
                    }
                    
                }
                else{
                    system.debug('Response>>'+response);
                    for(ReqOutBoundBodyWrap re: payloadRecordList) {
                        LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout Exception', re.RecordId,  'InvoiceCreationOutbound', 'APInvoiceCreationCallout','Failure', false));
                    }
                }
            }
            
        }catch(exception ex){
            system.debug('ex>>'+ex.getmessage());
            for(String re: invoiceIds) {
                LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',re));
            }
        }finally {
            system.debug('LogList>>'+LogList);
            insert LogList;
            if(!apInvoicesToUpdate.isEmpty()){
                update apInvoicesToUpdate;
            }
        }
        
    }
    
    public static List<ReqOutBoundBodyWrapLine> APInvoiceCalloutFromFGRdetailLines(AP_Invoice__c inv){
        String projectCodeValue = inv.Customer_Unit__c != null ? inv.Sales_Booking__r.Project__r.Project_Code__c :
        inv.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Code__c;
        String nameValue        = inv.FGR_Payment_Schedule__r.Name != null ? inv.FGR_Payment_Schedule__r.Name : inv.Name;
        List<ReqOutBoundBodyWrapLine> lineList = new List<ReqOutBoundBodyWrapLine>();
        ReqOutBoundBodyWrapLine line = new ReqOutBoundBodyWrapLine();
        //line.LineNumber = 1;
        line.Attribute1  = inv.Id;
        line.Attribute2  = inv.FGR_Payment_Schedule__r.Name + '-' + inv.Name;
        line.Attribute3  = 'FGR Invoices';
        line.Attribute4  = projectCodeValue;
        line.Attribute5  = nameValue + '-' + inv.Name;
        line.Attribute6  = inv.Fixed_Guaranteed_Returns__r.Account__r.Name; //
        line.Attribute7  = inv.FGR_Payment_Schedule__r.Name + '-' + inv.Name;
        line.Attribute8  = inv.Name;
        line.SupplierId  = inv.Fixed_Guaranteed_Returns__r.Account__r.OracleSupplierID__c ;
        line.LineAmount = inv.Due_Amount__c !=null ? inv.Due_Amount__c.setScale(2, RoundingMode.HALF_UP) : 0;
        // if(cs.Tax_Classification_Code__c!=null)
        //     line.TaxClassificationCodes = cs.Tax_Classification_Code__c;//'AE_ZERO';
        line.LineDescription = '';
        
        lineList.add(line);
        return lineList;
        
    }
    
    public static List<ReqOutBoundBodyWrapLine> APInvoiceCalloutLines(AP_Invoice__c ap){
        String projectCodeValue = ap.Case__r.Existing_Customer_Unit__c != null ?
            ap.Case__r.Existing_Customer_Unit__r.Sales_Booking__r.Project__r.Project_Code__c :
        ap.Case__r.EOI__r.Project__r.Project_Code__c;
        String nameValue     = ap.Case__r.Existing_Customer_Unit__c != null ? ap.Case__r.Existing_Customer_Unit__r.Name : ap.Case__r.EOI__r.Name;
        List<ReqOutBoundBodyWrapLine> lineList = new List<ReqOutBoundBodyWrapLine>();
        ReqOutBoundBodyWrapLine line = new ReqOutBoundBodyWrapLine();
        //line.LineNumber = 1;
        line.Attribute1  = ap.Id;
        line.Attribute2  = ap.Name;
        line.Attribute3  = 'Customer Refunds';
        line.Attribute4  = projectCodeValue;
        line.Attribute5  = nameValue;
        line.Attribute6  = ap.Account__r.Name; //
        line.Attribute7  = ap.Name;
        line.Attribute8  = ap.Case__r.Receipt__r.Name;
        line.SupplierId  = ap.Account__r.OracleSupplierID__c ;
        line.LineAmount = ap.Refund_Amount__c.setScale(2, RoundingMode.HALF_UP);
        if(ap.Case__r.Tax_Classification_Code__c!=null)
            line.TaxClassificationCodes = ap.Case__r.Tax_Classification_Code__c;//'AE_ZERO';
        line.LineDescription = '';        
        lineList.add(line);
        return lineList;       
    }
    
    public static String getPeritodStr(Date dt){
        return (Utility.getMonthName(dt.month()) + '-' +String.valueOf(dt.year()).subString(2,4));
    }
    
    public static string yyyymmddDateFormat(Date dt){
        if(dt==null)
            return null;
        return dt.year()+'-'+String.valueOf(Integer.valueOf(dt.month())).leftPad(2, '0')+'-'+String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');
    }
    
    @future(callout=true)
    public static void apCMCalloutFromFGRdetails(List<String> apCMIds) {
        Id caseId;
        List<Exception__c> logList = new List<Exception__c>();
        List<AP_Credit_Memo__c> apCreditMemosToInsert = new List<AP_Credit_Memo__c>();
        try {
            
            Map<id,AP_Credit_Memo__c> apIdVsapCMIdMap = QueryHelper.getAPCMRecords(apCMIds);
            
            List<ReqOutBoundBodyWrap> payloadRecordList = new List<ReqOutBoundBodyWrap>();
            for (AP_Credit_Memo__c apCm: apIdVsapCMIdMap.values()) {
                String businessUnitValue = apCm.Customer_Unit__c != null ? apCm.Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name 
                    : apCm.Sales_Booking__r.Project__r.Operating_Unit__r.Name;
                
                String legalEntityValue = apCm.Customer_Unit__c != null ? apCm.Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c 
                    : apCm.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c;
                
                String projectName = apCm.Customer_Unit__c != null ? apCm.Customer_Unit__r.Sales_Booking__r.Project__r.Name 
                    : apCm.Sales_Booking__r.Project__r.Name;
                String unitName = apCm.Customer_Unit__c != null ? apCm.Customer_Unit__r.Name 
                    : null;
                
                caseId = apCm.Case__c;
                ReqOutBoundBodyWrap  reqObj = new ReqOutBoundBodyWrap();
                reqObj.RecordId = apCm.Id;
                reqObj.SourceSystem = 'Salesforce' ;
                reqObj.BusinessUnit = !String.isBlank(businessUnitValue) ? businessUnitValue : '';
                reqObj.Supplier = apCm.AP_Invoice__r.Fixed_Guaranteed_Returns__r.Account__r.Name;// Agent number
                reqObj.OracleSupplierId =  apCm.AP_Invoice__r.Fixed_Guaranteed_Returns__r.Account__r.OracleSupplierID__c;//(cmd.Agency__r.OracleSupplierID__c != null) ?  cmd.Agency__r.OracleSupplierID__c : cmd.User__r.OracleSupplierID__c;
                reqObj.SupplierSite = 'Customer FGR';
                reqObj.SFsupplierid =  apCm.AP_Invoice__r.Fixed_Guaranteed_Returns__r.Account__c;
                reqObj.LegalEntity = !String.isBlank(legalEntityValue) ? legalEntityValue : '';
                reqObj.SalesforceInvoiceNumber =  apCm.AP_Invoice__r.FGR_Payment_Schedule__r.Name + '-' + apCm.Name;
                reqObj.InvoiceNumber =  apCm.AP_Invoice__r.FGR_Payment_Schedule__r.Name + '-' + apCm.Name;
                reqObj.InvoiceAmount = apCm.AP_Credit_Amount__c != null ? apCm.AP_Credit_Amount__c.setScale(2, RoundingMode.HALF_UP) : 0;
                reqObj.InvoiceType = 'Credit memo';
                reqObj.InvoiceCurrency = 'AED' ;
                reqObj.HeaderDescription = apCm.AP_Invoice__r.FGR_Payment_Schedule__r.Name + '-' + apCm.Name;
                reqObj.InvoiceDate = yyyymmddDateFormat(apCm.Billing_Date__c);
                reqObj.PaymentTerms = 'Immediate' ;
                reqObj.AccountingDate = yyyymmddDateFormat(apCm.GL_Date__c);
                reqObj.PayGroup = 'FGR Invoices';
                reqObj.InvoiceGroup = 'FGR Invoices';
                reqObj.InvoiceSource = 'FGR Invoices';
                reqObj.lines = APCMCalloutFromFGRdetailLines(apCm);
                
                payloadRecordList.add(reqObj);
            }
            
            if(!payloadRecordList.isEmpty()) {
                String responseStr;
                String authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_INVOICECREATION_TOKEN);
                string paylaod = JSON.serialize(payloadRecordList);
                paylaod = paylaod.replaceAll('null', '""');
                paylaod = paylaod.replaceAll('(?i),?"attachments":""', '');
                
                httpResponse response = Utility.OutboundAuthBearerPost(MDT_FUSION_INVOICECREATION_SETTING,paylaod,authToken);
                responseStr = response.getBody();
                system.debug('response responseStr>> '+responseStr);
                
                if(response.getStatusCode() == 200) {
                    List<ResOutboundRespWrap> resWrapLst ;
                    if(response.getBody() != '' && response.getBody() != null) {
                        resWrapLst = (List<ResOutboundRespWrap>)Json.deserialize(response.getBody(), List<ResOutboundRespWrap>.class);
                        system.debug('resWrapLst>> '+resWrapLst);
                        if(!resWrapLst.isEmpty()) {
                            for(ResOutboundRespWrap respWrap1 :resWrapLst) {
                                System.Debug('RN respWrap1 ==>'+respWrap1);
                                if(respWrap1.Status == 'SUCCESS'){
                                    if(respWrap1.InvoiceId != null && respWrap1.RecordId != null) {
                                        AP_Credit_Memo__c apCM = new AP_Credit_Memo__c(Id = respWrap1.RecordId, Oracle_AP_CM_Id__c = respWrap1.InvoiceId);
                                        apCreditMemosToInsert.add(apCM);
                                    }
                                }
                                
                                logList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', respWrap1.RecordId,  'InvoiceCreationOutbound', 'apCMCalloutFromFGRdetails',respWrap1.Status, false));
                            }
                        }                        
                    }
                    
                } else {
                    System.debug('Response>> '+response);
                    logList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout Exception', caseId,  'InvoiceCreationOutbound', 'apCMCalloutFromFGRdetails','Failure', false));
                }
            }
            
        } catch(exception ex) {
            System.debug('ex>> '+ex.getmessage());
            logList.add(Logger.createExceptionLog('Exception', ex, 'Integration Exception', null));
            
        } finally {
            insert logList;
            if(!apCreditMemosToInsert.isEmpty()) {
                update apCreditMemosToInsert;
            }
        } 
    }
    
    public static List<ReqOutBoundBodyWrapLine> APCMCalloutFromFGRdetailLines(AP_Credit_Memo__c apCM) {
        String projectCodeValue = apCM.Customer_Unit__c != null ?  apCM.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Code__c :
        apCM.Sales_Booking__r.Project__r.Project_Code__c;
        String nameValue        = apCM.AP_Invoice__r.FGR_Payment_Schedule__r.Name != null ? apCM.AP_Invoice__r.FGR_Payment_Schedule__r.Name : apCM.Name;
        List<ReqOutBoundBodyWrapLine> lineList = new List<ReqOutBoundBodyWrapLine>();
        ReqOutBoundBodyWrapLine line = new ReqOutBoundBodyWrapLine();
        //line.LineNumber = 1;
        line.Attribute1  = apCM.Id;
        line.Attribute2  = apCM.AP_Invoice__r.FGR_Payment_Schedule__r.Name + '-' + apCM.Name;
        line.Attribute3  = 'FGR Invoices - Set off';
        line.Attribute4  = projectCodeValue;
        line.Attribute5  = nameValue + '-' + apCM.Name;
        line.Attribute6  = apCM.AP_Invoice__r.Fixed_Guaranteed_Returns__r.Account__r.Name; //
        line.Attribute7  = apCM.AP_Invoice__r.FGR_Payment_Schedule__r.Name + '-' + apCM.Name;
        line.Attribute8  = apCM.Name;
        line.SupplierId  = apCM.AP_Invoice__r.Fixed_Guaranteed_Returns__r.Account__r.OracleSupplierID__c ;
        line.LineAmount = apCM.AP_Credit_Amount__c != null ?  apCM.AP_Credit_Amount__c.setScale(2, RoundingMode.HALF_UP) : 0;
        line.LineDescription = '';
        
        lineList.add(line);
        return lineList;
    }
    
    //AP invoice by prajwal//
    @future(callout=true)
    public static void APInvoiceCreationCalloutForInvoice(List<Id> apInvoiceIds) {
        List<Exception__c> LogList = new List<Exception__c>();
        List<AP_Invoice__c> invoicesToUpdate = new List<AP_Invoice__c>();
        try {
            Map<Id, AP_Invoice__c> invoiceMap = QueryHelper.getAPInvoices(apInvoiceIds);
            Map<Id, List<AP_Invoice_Item__c>> itemsByInvoice = QueryHelper.getAPInvoiceItems(invoiceMap.keySet());
            Map<Id, List<ContentVersion>> commDetailToContentVersion = getAttachmentsForInvoices(invoiceMap);
            
            List<ReqOutBoundBodyWrap> payloadRecordList = new List<ReqOutBoundBodyWrap>();
            for (AP_Invoice__c inv : invoiceMap.values()) {
                Commission_Detail__c cd = inv.Commission_Detail__r;
                
                Boolean isAgency = cd.Agency__c != null;
                
                ReqOutBoundBodyWrap reqObj = new ReqOutBoundBodyWrap();
                reqObj.RecordId = inv.Id;
                reqObj.SourceSystem = 'Salesforce';
                reqObj.BusinessUnit = cd.Sales_Booking__r.Project__r.Operating_Unit__r.Name;
                reqObj.Supplier = isAgency ? cd.Agency__r.Name : inv.Candidate__r.Name + '-' + inv.Candidate__r.Alias;
                reqObj.OracleSupplierId = isAgency ? cd.Agency__r.OracleSupplierID__c : inv.Candidate__r.OracleSupplierID__c;
                reqObj.SFsupplierid = isAgency ? cd.Agency__c : inv.Candidate__c;
                reqObj.SupplierSite = (isAgency && cd.Agency__r.OracleSupplierID__c != null) ? Label.InvoiceCreation_Broker : Label.InvoiceCreation_Staff;
                reqObj.LegalEntity = cd.Sales_Booking__r.Project__r.Operating_Unit__r.Legal_Entity_Name__c;
                reqObj.SalesforceInvoiceNumber = inv.Name;
                reqObj.InvoiceNumber = (cd.Supplier_Invoice_Number__c != null) ? cd.Supplier_Invoice_Number__c : inv.Name;
                
                Decimal due = inv.Due_Amount__c != null ? inv.Due_Amount__c : 0;
                Decimal vat = inv.VAT_Amount__c != null ? inv.VAT_Amount__c : 0;
                reqObj.InvoiceAmount = (isAgency ? due + vat : due).setScale(2, RoundingMode.HALF_UP);
                
                reqObj.InvoiceType = 'Standard';
                reqObj.InvoiceCurrency = 'AED';
                reqObj.HeaderDescription = 'Commission Payable';
                reqObj.InvoiceDate = (cd.Supplier_Invoice_Date__c != null)
                    ? yyyymmddDateFormat(cd.Supplier_Invoice_Date__c)
                    : yyyymmddDateFormat(inv.CreatedDate.date());
                reqObj.PaymentTerms = 'Immediate';
                reqObj.AccountingDate = yyyymmddDateFormat(inv.CreatedDate.date());
                reqObj.attachments = getAttachments(inv.Commission_Detail__c, commDetailToContentVersion);
                
                if (cd.RecordType.Name == 'Employee Commission') {
                    reqObj.PayGroup = 'Internal Commission';
                    reqObj.InvoiceGroup = 'Internal Commission';
                    reqObj.InvoiceSource = 'Internal Commission';
                } else if (cd.RecordType.Name == 'Broker Commission') {
                    reqObj.PayGroup = 'External Commission';
                    reqObj.InvoiceGroup = 'External Commission';
                    reqObj.InvoiceSource = 'External Commission';
                }
                
                reqObj.lines = invoiceCalloutLines(inv, itemsByInvoice.get(inv.Id), isAgency);
                payloadRecordList.add(reqObj);
            }
            
            if (!payloadRecordList.isEmpty()) {
                String responseStr, authToken;
                if (!Test.isRunningTest()) {
                    authToken = Utility.getAPI_Oracle_Token(MDT_FUSION_INVOICECREATION_TOKEN);
                } else {
                    authToken = 'TestToken';
                }
                String paylaod = JSON.serialize(payloadRecordList);
                System.debug('paylaod1:  ' + paylaod);
                
                httpResponse response = Utility.OutboundAuthBearerPostForAP(MDT_FUSION_INVOICECREATION_SETTING, paylaod, authToken);
                responseStr = response.getBody();
                System.debug('responseStr >>' + responseStr);
                List<ResOutboundRespWrap> resWrapLst;
                
                if (response.getStatusCode() == 200) {
                    String responseStatus;
                    if (response.getBody() != '' && response.getBody() != null) {
                        resWrapLst = (List<ResOutboundRespWrap>) Json.deserialize(response.getBody(), List<ResOutboundRespWrap>.class);
                        if (!resWrapLst.isEmpty()) {
                            for (ResOutboundRespWrap respWrap1 : resWrapLst) {
                                if (respWrap1.Status == 'SUCCESS') {
                                    responseStatus = 'SUCCESS';
                                    AP_Invoice__c upd = new AP_Invoice__c();
                                    upd.Id = respWrap1.RecordId;
                                    upd.Oracle_Invoice_Id__c = respWrap1.InvoiceId;
                                    invoicesToUpdate.add(upd);
                                } else if (respWrap1.Status == 'ERROR' && respWrap1.ErrorReason.Contains(System.label.InvoiceAPI_Error_Description)) {
                                    if (String.isNotBlank(respWrap1.InvoiceId)) {
                                        responseStatus = 'SUCCESS';
                                        AP_Invoice__c upd = new AP_Invoice__c();
                                        upd.Id = respWrap1.RecordId;
                                        upd.Oracle_Invoice_Id__c = respWrap1.InvoiceId;
                                        invoicesToUpdate.add(upd);
                                    } else {
                                        responseStatus = 'ERROR';
                                    }
                                } else {
                                    responseStatus = 'ERROR';
                                }
                                LogList.add(Logger.createIntegrationLog('AP Callout', paylaod, responseStr, 'Integration Callout', respWrap1.RecordId, 'InvoiceCreationOutbound', 'APInvoiceCreationCalloutForInvoice', responseStatus, false));
                            }
                        }
                    }
                } else if (response.getStatusCode() == 400 && response.getBody() != '' && response.getBody() != null) {
                    resWrapLst = (List<ResOutboundRespWrap>) Json.deserialize(response.getBody(), List<ResOutboundRespWrap>.class);
                    if (!resWrapLst.isEmpty()) {
                        for (ResOutboundRespWrap eachResponse : resWrapLst) {
                            LogList.add(Logger.createIntegrationLog('AP Callout', paylaod, responseStr, 'Integration Callout Exception', payloadRecordList[0].RecordId, 'InvoiceCreationOutbound', 'APInvoiceCreationCalloutForInvoice', 'Failure', false));
                        }
                    }
                } else {
                    system.debug('Response>>' + response);
                    LogList.add(Logger.createIntegrationLog('AP Callout', paylaod, responseStr, 'Integration Callout Exception', payloadRecordList[0].RecordId, 'InvoiceCreationOutbound', 'APInvoiceCreationCalloutForInvoice', 'Failure', false));
                }
            }
        } catch (Exception ex) {
            System.debug('ex>>' + ex.getMessage());
            LogList.add(Logger.createExceptionLog('AP Callout Exception', ex, 'Integration Exception', null));
        } finally {
            INSERT LogList;
            if (!invoicesToUpdate.isEmpty()) {
                UPDATE invoicesToUpdate;
            }
        }
    }
    
    public static List<ReqOutBoundBodyWrapLine> invoiceCalloutLines(AP_Invoice__c inv, List<AP_Invoice_Item__c> items, Boolean isAgency) {
        List<ReqOutBoundBodyWrapLine> lineList = new List<ReqOutBoundBodyWrapLine>();
        Commission_Detail__c cd = inv.Commission_Detail__r;
        Decimal baseAmount = (inv.Due_Amount__c != null ? inv.Due_Amount__c : 0).setScale(2, RoundingMode.HALF_UP);
        
        if (items == null || items.isEmpty()) {
            lineList.add(buildInvoiceLine(inv, cd, isAgency, baseAmount));
            return lineList;
        }
        
        Decimal totalPct = 0;
        for (AP_Invoice_Item__c it : items) {
            totalPct += (it.Commission_Percent__c != null ? it.Commission_Percent__c : 0);
        }
        
        Decimal remaining = baseAmount;
        for (Integer i = 0; i < items.size(); i++) {
            Decimal lineAmt;
            if (items.size() == 1 || totalPct == 0) {
                lineAmt = (i == 0) ? baseAmount : 0;
            } else if (i == items.size() - 1) {
                lineAmt = remaining;
            } else {
                Decimal pct = items[i].Commission_Percent__c != null ? items[i].Commission_Percent__c : 0;
                lineAmt = (baseAmount * pct / totalPct).setScale(2, RoundingMode.HALF_UP);
            }
            remaining -= lineAmt;
            lineList.add(buildInvoiceLine(inv, cd, isAgency, lineAmt));
        }
        return lineList;
    }
    
    private static ReqOutBoundBodyWrapLine buildInvoiceLine(AP_Invoice__c inv, Commission_Detail__c cd, Boolean isAgency, Decimal lineAmount) {
        ReqOutBoundBodyWrapLine line = new ReqOutBoundBodyWrapLine();
        line.Attribute1 = inv.Id;
        line.Attribute2 = inv.Name;
        line.Attribute3 = isAgency ? 'External brokers' : 'Employees';
        line.Attribute4 = cd.Sales_Booking__r.Project__r.Project_Code__c;
        line.Attribute5 = cd.Customer_Unit__r.Name;
        line.Attribute6 = cd.Customer_Unit__r.Account__r.Name;
        line.Attribute7 = '';
        line.Attribute8 = '';
        line.SupplierId = isAgency ? cd.Agency__r.OracleSupplierID__c : inv.Candidate__r.OracleSupplierID__c;
        line.LineAmount = lineAmount;
        if (isAgency && cd.Agency__r.OracleSupplierID__c != null) {
            //line.TaxClassificationCodes = inv.Tax_Classification_Codes__c;
        }
        line.LineDescription = '';
        line.CdNumber = cd?.Name;
        return line;
    }
    
    private static Map<Id, List<ContentVersion>> getAttachmentsForInvoices(Map<Id, AP_Invoice__c> invoiceMap) {
        Map<Id, List<ContentVersion>> result = new Map<Id, List<ContentVersion>>();
        Set<Id> cdIds = new Set<Id>();
        for (AP_Invoice__c inv : invoiceMap.values()) {
            if (inv.Commission_Detail__c != null) cdIds.add(inv.Commission_Detail__c);
        }
        if (cdIds.isEmpty()) return result;
        
        Map<Id, Id> docToCd = new Map<Id, Id>();
        for (ContentDocumentLink cdl : [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN :cdIds]) {
            docToCd.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
        }
        if (docToCd.isEmpty()) return result;
        
        for (ContentVersion cv : [SELECT Id, Title, FileExtension, VersionData, ContentDocumentId
                                  FROM ContentVersion
                                  WHERE ContentDocumentId IN :docToCd.keySet() AND IsLatest = true]) {
                                      Id cdId = docToCd.get(cv.ContentDocumentId);
                                      if (!result.containsKey(cdId)) result.put(cdId, new List<ContentVersion>());
                                      result.get(cdId).add(cv);
                                  }
        return result;
    }
    //AP invoice by prajwal End
    
    //OutBound to update status
    public class ReqInboundStatusData {
        String SFID;
        String FusionInvoiceId;
        String OracleStatus;
        String OracleComment;
    }
    public class ResponseWrapper {
        String status;
        integer statusCode;
        String message;
        String FusionInvoiceId;
        String SFID;
        
        public ResponseWrapper() {}
        
        public ResponseWrapper(String status,Integer statusCode,String message,String fusionID,String SFID) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.FusionInvoiceId = fusionID;
            this.SFID = SFID;
        }
        
    }
    
    public class ReqOutBoundBodyWrap{
        String RecordId;
        String SourceSystem;
        String BusinessUnit;
        String Supplier;
        String SupplierSite;
        String LegalEntity;
        String SalesforceInvoiceNumber;
        String InvoiceNumber;
        Decimal InvoiceAmount;
        String InvoiceType='Standard';
        String InvoiceCurrency = 'AED';
        String HeaderDescription;
        String InvoiceDate;
        String PaymentTerms = 'Immediate';
        String AccountingDate;
        String OracleSupplierId;
        String SFsupplierid; //K1
        List<ReqAttachments> attachments;
        public List<ReqOutBoundBodyWrapLine> lines;
        String PayGroup;
        String InvoiceGroup;
        String InvoiceSource;
    }
    public class ReqOutBoundBodyWrapLine{
        public Integer LineNumber=1;
        public String Attribute1;// Commission RecordId
        public String Attribute2; //Commission Name
        public String Attribute3;//Commission Type
        public String Attribute4;//Project Name
        public String Attribute5;//Unit Name
        public String Attribute6;//Customer Name
        public String Attribute7;//TD
        public String Attribute8;//TD
        public String SupplierId;//TD
        public Decimal LineAmount;
        public String TaxClassificationCodes = 'AE_ZERO';// 'AE_ZERO';//'AE_STD_5%'
        public String LineDescription;
        public String CdNumber; //K1
    }
    
    public class ReqAttachments{
        public String FileName;//='Image.png';
        public String FileContents;//='"R0lGODlhEAAQALMAAIuWq6WxwwFGevn9/9Xz//H7/+z6/+77//b9//r///z//////wAAAAAAAAAAAAAAACH5BAEAAAsALAAAAAAQABAAAARKcMlJq7026M1DDUQoih4FAmiqAtM5vqzkGnRNx4t77PyOu4WgMPgjAAiCpFJQKB4Rr5CTMKhaq7/AMcHtcnGSo2JMHoMXqzRmHQEAOw==';
        
    }
    
    public class ResOutboundRespWrap {
        String ErrorDetails;
        String ErrorCode;
        String ErrorReason;
        String InvoiceId;
        String InvoiceNumber;
        String RecordId;
        String Status;
    }    
}