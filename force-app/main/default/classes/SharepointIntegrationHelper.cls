/*
Class Name : SharepointIntegrationHelper()
Description: Class that calls sharepoint to upload files
Author: Harshal Patil
Created Date: 08/01/2023
*/
public without sharing class SharepointIntegrationHelper {
    public static Sharepoint_Credentials__mdt sharePointCreds;
    public static String getAccessToken(){
        try{
            sharePointCreds   = Sharepoint_Credentials__mdt.getInstance('SP_01');
            String key        = EncodingUtil.urlEncode(sharePointCreds.Client_Id__c,'UTF-8');
            String secret     = EncodingUtil.urlEncode(sharePointCreds.Client_Secret__c,'UTF-8');
            String grant_type = sharePointCreds.Grant_Type__c;
            String resource   = sharePointCreds.Resource__c;
            String endpoint   = sharePointCreds.AuthEndpoint__c;
            
            String messageBody='client_id='+key+
                '&client_secret='+secret+ 
                '&resource='+resource+ 
                '&grant_type='+grant_type;
            
            system.debug('*****messageBody= '+messageBody);
            Http httpToken = new Http();
            HttpRequest req = new HttpRequest();
            req.setBody(messageBody);
            req.setHeader('content-type', 'application/x-www-form-urlencoded');
            req.setHeader('Content-length', String.valueOf(messageBody.length()));
            req.setHeader('Accept', 'application/json');
            req.setMethod('POST'); 
            req.setEndpoint(endpoint);
            
            
            String responseText;
            HttpResponse response = httpToken.send(req);
            
            if(response.getStatusCode()==200){            
                responseText = response.getBody();
                System.debug('Response Text : '+responseText);
                Map<String,object> responseMap =(Map<String,object>)JSON.deserializeUntyped(responseText);  
                string token=String.valueOf(responseMap.get('access_token'));
                System.debug('Token : '+token);
                system.debug('responseMap:' + responseMap);
                return token;
            }
            else{
                responseText = response.getBody();
                system.debug('Response Text : '+responseText);
            }
            return '';
        }
        catch(Exception ex){
            system.debug('********getAccessToken exception = '+ex.getMessage());
            return '';
        }
    }
    
    @future(callout=true)	
    public static void callSharepointFileCreationEndpoint(String serializeFileWrapperRecord, String recId,string docId, String objName ){
        fileWrapper fileRec     = new fileWrapper();
        fileRec                        = (fileWrapper)JSON.deserialize(serializeFileWrapperRecord,fileWrapper.class);
        String token                           = getAccessToken();
        sharePointCreds                        = Sharepoint_Credentials__mdt.getInstance('SP_02');
        String folderPath                      = sharePointCreds.Folder_Path__c;
        String fileName                        = '';
        List<Document__c> documentList        = new List<Document__c>();
        String extn                            = '';
        string contentType                     = '';
        String folderPathValue                 = folderPath.replace(' ', '%20');
        Map<String,object> responseMap         = new Map<String,object>();
        String ServerRelativeUrl               = '';
        Map<String,Object> responseRelativeUrl = new Map<String,Object>();
        String completeUrl;
        if(fileRec != null){
            if(fileRec.PathOnClient != null){
                fileName                        = fileRec.PathOnClient.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                extn                            = fileRec.fileExtension.contains('/') ? getExtension(fileRec.fileExtension) : fileRec.fileExtension;//fileRec.PathOnClient.substringAfter('.');
                contentType                     = ContentType(extn);    
                system.debug('fileName ===> ' + fileName);
                system.debug('fileRec.PathOnClient ==> ' + fileRec.PathOnClient);

            }
            else{
                fileName                        = fileRec.fileName.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                extn                            = fileRec.fileExtension.contains('/') ? getExtension(fileRec.fileExtension) : fileRec.fileExtension;
                contentType                     = ContentType(extn);   
            }
            
            system.debug('filename '+fileRec.fileExtension);
            HttpRequest req = new HttpRequest(); 
            system.debug('file base64 > '+fileRec.VersionData);
            system.debug('file base64 > '+fileRec.fileBody);
            system.debug('file base64 > '+string.valueOf(fileRec.fileBody));
            system.debug('set end point ==> ' + sharePointCreds.Sharepoint_Base_URL__c+'/'+sharePointCreds.Sharepoint_Site_URL__c+'/GetFolderByServerRelativeUrl(\'/'+folderPathValue+'\')/Files/add(url=\''+fileName+'\',overwrite=true)');
            req.setEndpoint(sharePointCreds.Sharepoint_Base_URL__c+'/'+sharePointCreds.Sharepoint_Site_URL__c+'/GetFolderByServerRelativeUrl(\'/'+folderPathValue+'\')/Files/add(url=\''+fileName+'\',overwrite=true)');
            req.setMethod('POST'); 
            req.setHeader('Authorization','Bearer ' + token);
            req.setHeader('Content-type', contentType);
            req.setHeader('accept', 'application/json;odata=verbose');
            Http http = new Http();
            system.debug('fileRec.VersionData '+fileRec.VersionData);
            if(fileRec.VersionData != null)
                req.setBodyAsBlob(fileRec.VersionData);
            else
                req.setBodyAsBlob(fileRec.fileBody);
            string DocType ='';
            if(fileRec.DocType != null)
                DocType =fileRec.DocType;
            else
                DocType =fileRec.fileType;
            HTTPResponse response       = http.send(req);
            if(response.getStatusCode() == 200){
                String baseUrl;
                System.debug('Body '+response.getBody());
                responseMap =(Map<String,object>)JSON.deserializeUntyped(response.getBody());
                ServerRelativeUrl      = JSON.serialize(responseMap.get('d'));
                responseRelativeUrl    = (Map<String,Object>)JSON.deserializeUntyped(ServerRelativeUrl);
                system.debug('responseRelativeUrl '+responseRelativeUrl.get('ServerRelativeUrl'));
                baseUrl                = sharePointCreds.Sharepoint_Base_URL__c + '';
                completeUrl            = baseUrl + String.valueOf(responseRelativeUrl.get('ServerRelativeUrl'));
                system.debug('ServerRelativeUrl '+ServerRelativeUrl);
                System.debug('completeUrl ::::: ' + completeUrl);
                System.debug('objName ::::: '+ objName);
                system.debug('docId ::::: '+ docId);
                system.debug('responseRelativeUrl ::::: '+ responseRelativeUrl);
                Document__c doc = new Document__c();
                if(String.isNotBlank(docId)){
                    doc.Id = docId;
                }
                if(responseRelativeUrl != null ){
                    doc.Unique_Id__c  = string.valueOf(responseRelativeUrl.get('UniqueId'));
                }
                doc.File_URL__c         = completeUrl;
                doc.Lead__c = objName == 'Lead' ? recId : null;
                doc.Buyer__c = objName == 'Buyer__c' ? recId : null;
                doc.Sales_Offer__c = objName == 'Sales_Offer__c' ? recId : null;// Added by Amay 
                doc.Inventory__c        = objName == 'Inventory__c' ? recId : null;
                doc.EOI__c              = objName == 'EOI__c' ? recId : null;
                doc.Sales_Booking__c    = objName == 'Sales_Booking__c' ? recId : null;
                doc.Document_Type__c    = DocType != null ? DocType : '';
                doc.FileExtension__c    = extn != null ? extn : '';
                doc.Receipt__c          = objName == 'Receipt__c' ? recId : null;
                doc.Invoice__c          = objName == 'Invoice__c' ? recId : null;
                doc.Case__c             = objName == 'Case' ? recId : null;
                doc.Customer_Unit__c    = objName == 'Customer_Unit__c' ? recId : null;
                doc.Synced_from_Broker_Portal__c = fileRec.sentFromBrokerPortal != null ? fileRec.sentFromBrokerPortal : false;
                documentList.add(doc);
            }else{
                system.debug('Response : '+ response.getBody());
            }
        }
        if(documentList.size()>0){
            upsert documentList;
            system.debug('document > '+documentList[0]);
        }
    }
    
    // Added by Amay to be consumed from AttachmentTrigger handler for syncing SO
    @future(callout=true)
    public static void callSharepointFileCreationEndpoint(Set<Id> attchIdSet, String documentType, Boolean deleteAttachments){
        System.debug('Share point integration method ');
                
        List<Attachment> lstAttachmentToBeSynced = [Select Id, Name, Body, parentId, TYPEOF parent  WHEN Sales_Offer__c THEN Inventory__c, Agency__c,
                                                    Customer_Email__c, Customer_Name__c, Created_by_Batch__c	
                                                    WHEN Customer_Unit__c THEN Sales_Booking__c END from Attachment where Id in : attchIdSet];
            
        List<Sales_Offer__c> lstSO = new List<Sales_Offer__c>();
        List<Customer_Unit__c> customerUnitList = new List<Customer_Unit__c>();
        EmailTemplate template = [SELECT Id, Subject, HtmlValue, Body
                                  FROM EmailTemplate WHERE DeveloperName = 'SalesOfferGeneratedNotification' LIMIT 1];
        
        List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
        
        for(Attachment attch  : lstAttachmentToBeSynced){
            FileWrapper fileRec= new FileWrapper();
            fileRec.VersionData = attch.Body;
            fileRec.fileName = attch.Name;
            fileRec.fileExtension = attch.Name.split('\\.')[1];
            fileRec.fileBody = attch.Body;
            fileRec.DocType = documentType;
            fileRec.fileType = attch.Name.split('\\.')[1];
            
            String recId = attch.ParentId;
            String objName = attch.parentId.getSObjectType().getDescribe().getName();
            
            String token                           = getAccessToken();
            sharePointCreds                        = Sharepoint_Credentials__mdt.getInstance('SP_02');
            String folderPath                      = sharePointCreds.Folder_Path__c;
            String fileName                        = '';
            List<Document__c> documentList        = new List<Document__c>();
            String extn                            = '';
            string contentType                     = '';
            String folderPathValue                 = folderPath.replace(' ', '%20');
            Map<String,object> responseMap         = new Map<String,object>();
            String ServerRelativeUrl               = '';
            Map<String,Object> responseRelativeUrl = new Map<String,Object>();
            String completeUrl;
            if(fileRec != null){
                if(fileRec.PathOnClient != null){
                    fileName                        = fileRec.PathOnClient.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                    extn                            = fileRec.fileExtension;//fileRec.PathOnClient.substringAfter('.');
                    contentType                     = ContentType(extn);     
                }
                else{
                    fileName                        = fileRec.fileName.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                    extn                            = fileRec.fileExtension;
                    contentType                     = ContentType(extn);   
                }
                
                system.debug('filename '+fileRec.fileExtension);
                HttpRequest req = new HttpRequest(); 
                system.debug('file base64 > '+fileRec.VersionData);
                system.debug('file base64 > '+fileRec.fileBody);
                req.setEndpoint(sharePointCreds.Sharepoint_Base_URL__c+'/'+sharePointCreds.Sharepoint_Site_URL__c+'/GetFolderByServerRelativeUrl(\'/'+folderPathValue+'\')/Files/add(url=\''+fileName+'\',overwrite=true)');
                req.setMethod('POST'); 
                req.setHeader('Authorization','Bearer ' + token);
                req.setHeader('Content-type', contentType);
                req.setHeader('accept', 'application/json;odata=verbose');
                Http http = new Http();
                if(fileRec.VersionData != null)
                    req.setBodyAsBlob(fileRec.VersionData);
                else
                    req.setBodyAsBlob(fileRec.fileBody);
                string DocType ='';
                if(fileRec.DocType != null)
                    DocType =fileRec.DocType;
                else
                    DocType =fileRec.fileType;
                HTTPResponse response       = http.send(req);
                if(response.getStatusCode() == 200){
                    String baseUrl;
                    System.debug('Body '+response.getBody());
                    responseMap =(Map<String,object>)JSON.deserializeUntyped(response.getBody());
                    ServerRelativeUrl      = JSON.serialize(responseMap.get('d'));
                    responseRelativeUrl    = (Map<String,Object>)JSON.deserializeUntyped(ServerRelativeUrl);
                    baseUrl                = sharePointCreds.Sharepoint_Base_URL__c + '';
                    completeUrl            = baseUrl + String.valueOf(responseRelativeUrl.get('ServerRelativeUrl'));
                    System.debug('completeUrl ::::: ' + completeUrl);
                    System.debug('objName ::::: '+ objName);
                    // system.debug('docId ::::: '+ docId);
                    system.debug('responseRelativeUrl ::::: '+ responseRelativeUrl);
                    Document__c doc = new Document__c();
                   
                    if(responseRelativeUrl != null ){
                        doc.Unique_Id__c  = string.valueOf(responseRelativeUrl.get('UniqueId'));
                    }
                    doc.File_URL__c         = completeUrl;
                    
                    if(documentType == 'Sales_Offer__c'){
                        doc.Sales_Offer__c = recId;
                        Sales_Offer__c tempSO = (Sales_Offer__c) attch.parent;
                        doc.Inventory__c = tempSO.Inventory__c;
                        doc.Document_Type__c    = 'Sales Offer';
                        
                        if(tempSO.Created_by_Batch__c == true){
                            Sales_Offer__c so = new Sales_Offer__c();
                            so.Id = recId;
                            so.Synced_to_Sharepoint__c = true;
                            
                            lstSO.add(so);
                        }
                        
                        if(tempSO.Agency__c != null){
                            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                            mail.setToAddresses(new List<String>{tempSO.Customer_Email__c});
                            mail.setSubject(template.Subject);
                            String mailBody = template.Body.replace('{!Sales_Offer__c.Customer_Name__c}', tempSO.Customer_Name__c);
                            mail.setPlainTextBody(mailBody);
                            emailMessages.add(mail);
                        }

                    } else if(documentType == 'Customer_Unit__c'){
                        system.debug('attch.Name ==> ' + attch.Name);
                        doc.Customer_Unit__c    = recId;
                        Customer_Unit__c cu = (Customer_Unit__c) attch.parent;
                        doc.Sales_Booking__c = cu.Sales_Booking__c;
                        doc.Document_Type__c    = attch.Name.contains('SPA') ? 'Generated SPA' : attch.Name.contains('URRF') ? 'Generated URRF' : attch.Name.contains('Cancellation Notice') ? 'Cancellation Notice' : '';
                        List<Case> caseList = [SELECT Id FROM Case WHERE New_Customer_Unit__c =:cu.Id];
                        if(attch.Name.contains('Cancellation Notice')){
                            cu.Cancellation_Notice_Generated__c = true;
                            cu.Cancellation_Notice_Generated_Date__c = Date.today();
                            customerUnitList.add(cu);
                        }
                        if(caseList != NULL && caseList.size() > 0){
                            doc.Case__c = caseList[0].Id;
                        }
                    }
                    
                    doc.FileExtension__c    = extn != null ? extn : '';
                    
                    documentList.add(doc);
                }else{
                    system.debug('Response : '+ response.getBody());
                }
            }
            if(documentList.size()>0){
                insert documentList;
                system.debug('document > '+documentList[0]);
            }
        }
        if(lstSO .size() > 0){
            Database.update(lstSO);
        }
        if(customerUnitList.size() > 0){
            Database.update(customerUnitList);
        }
        if(lstAttachmentToBeSynced != null && lstAttachmentToBeSynced.size() > 0 && deleteAttachments){
            Database.delete(lstAttachmentToBeSynced);
        }
        if(emailMessages.size() > 0){
            //Messaging.sendEmail(emailMessages); //Disabled_Email_Activity - 01/08/2025
        }
    }


    // Added by Manushree to be consumed from AttachmentTrigger handler to generate LOA document. 
    @future(callout=true)
    public static void callSharepointFileCreationEndpoint(Set<Id> attchIdSet, String documentType, Boolean deleteAttachments,set<id> parentIdset){
        System.debug('Share point integration method Case LOA');
        System.debug('attchIdSet -->'+ attchIdSet);
        Map<Id,Id> caseDocumentMap = new Map<Id,Id>();
        List<Document__c> documentList = new List<Document__c>();
        for(Document__c document: [Select Id,Case__c from Document__c WHERE Document_Type__c = 'Generated LOA' AND Case__c IN:parentIdset]){
            caseDocumentMap.put(document.Case__c,document.Id);
        }
                
        List<Attachment> lstAttachmentToBeSynced = [Select Id, Name, Body, parentId	from Attachment where Name LIKE '%LOA%' AND Id IN:attchIdSet];

        system.debug('Attachments LOA --> '+lstAttachmentToBeSynced);
           //query for existing DOC where parentIDs in setparentIds & Map<parentId,document>(); 
        for(Attachment attch  : lstAttachmentToBeSynced){
            FileWrapper fileRec = new FileWrapper();
            fileRec.VersionData = attch.Body;
            fileRec.fileName = attch.Name;
            fileRec.fileExtension = attch.Name.split('\\.')[1];
            fileRec.fileBody = attch.Body;
            fileRec.DocType = documentType;
            fileRec.fileType = attch.Name.split('\\.')[1];
            
            String recId = attch.ParentId;
            String objName = attch.parentId.getSObjectType().getDescribe().getName();
            
            String token                           = getAccessToken();
            sharePointCreds                        = Sharepoint_Credentials__mdt.getInstance('SP_02');
            String folderPath                      = sharePointCreds.Folder_Path__c;
            String fileName                        = '';
            
            String extn                            = '';
            string contentType                     = '';
            String folderPathValue                 = folderPath.replace(' ', '%20');
            Map<String,object> responseMap         = new Map<String,object>();
            String ServerRelativeUrl               = '';
            Map<String,Object> responseRelativeUrl = new Map<String,Object>();
            String completeUrl;
            if(fileRec != null){
                if(fileRec.PathOnClient != null){
                    fileName                        = fileRec.PathOnClient.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                    extn                            = fileRec.fileExtension;//fileRec.PathOnClient.substringAfter('.');
                    contentType                     = ContentType(extn);     
                }
                else{
                    fileName                        = fileRec.fileName.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                    extn                            = fileRec.fileExtension;
                    contentType                     = ContentType(extn);   
                }
                
                system.debug('filename '+fileRec.fileExtension);
                HttpRequest req = new HttpRequest(); 
                system.debug('file base64 > '+fileRec.VersionData);
                system.debug('file base64 > '+fileRec.fileBody);
                req.setEndpoint(sharePointCreds.Sharepoint_Base_URL__c+'/'+sharePointCreds.Sharepoint_Site_URL__c+'/GetFolderByServerRelativeUrl(\'/'+folderPathValue+'\')/Files/add(url=\''+fileName+'\',overwrite=true)');
                req.setMethod('POST'); 
                req.setHeader('Authorization','Bearer ' + token);
                req.setHeader('Content-type', contentType);
                req.setHeader('accept', 'application/json;odata=verbose');
                Http http = new Http();
                if(fileRec.VersionData != null)
                    req.setBodyAsBlob(fileRec.VersionData);
                else
                    req.setBodyAsBlob(fileRec.fileBody);
                string DocType ='';
                if(fileRec.DocType != null)
                    DocType =fileRec.DocType;
                else
                    DocType =fileRec.fileType;
                HTTPResponse response       = http.send(req);
                if(response.getStatusCode() == 200){
                    String baseUrl;
                    System.debug('Body '+response.getBody());
                    responseMap =(Map<String,object>)JSON.deserializeUntyped(response.getBody());
                    ServerRelativeUrl      = JSON.serialize(responseMap.get('d'));
                    responseRelativeUrl    = (Map<String,Object>)JSON.deserializeUntyped(ServerRelativeUrl);
                    baseUrl                = sharePointCreds.Sharepoint_Base_URL__c + '';
                    completeUrl            = baseUrl + String.valueOf(responseRelativeUrl.get('ServerRelativeUrl'));
                    System.debug('completeUrl ::::: ' + completeUrl);
                    System.debug('objName ::::: '+ objName);
                    // system.debug('docId ::::: '+ docId);
                    system.debug('responseRelativeUrl ::::: '+ responseRelativeUrl);
                    Document__c doc = new Document__c();
                    if(caseDocumentMap != null && !caseDocumentMap.isEmpty() && caseDocumentMap.containskey(attch.ParentId)) {
                        doc.Id = caseDocumentMap.get(attch.ParentId);
                    }
                        
                    if(responseRelativeUrl != null ){
                        doc.Unique_Id__c  = string.valueOf(responseRelativeUrl.get('UniqueId'));
                    }
                    doc.File_URL__c         = completeUrl;
                    doc.Case__c             = recId;
                    doc.Document_Type__c    = 'Generated LOA';
                    doc.FileExtension__c    = extn != null ? extn : '';
                    documentList.add(doc);
                }else{
                    system.debug('Response : '+ response.getBody());
                }
            } 
        }

        if(documentList.size()>0){
            upsert documentList;
            system.debug('document > '+documentList[0]);
        }
        
        if(lstAttachmentToBeSynced != null && lstAttachmentToBeSynced.size() > 0 && deleteAttachments){
            Database.delete(lstAttachmentToBeSynced);
        } 
    }

    // Added by Amay to be consumed from AttachmentTrigger handler for Handover Notice Syncing to Sharepoint
    @future(callout=true)
    public static void callSharepointFileCreationEndpointForHandoverNotices(Set<Id> attchIdSet, Set<Id> cuIds, String documentType, Boolean deleteAttachments){
        System.debug('Share point integration method ');
        
        List<Customer_Unit__c> lstCU = new List<Customer_Unit__c>();
        
        
        Map<Id, Customer_Unit__c> mapCU = new Map<Id, Customer_Unit__c>([Select Id, Notice_Type__c from Customer_Unit__c where Id in : cuIds]);
                
        List<Attachment> lstAttachmentToBeSynced = [Select Id, Name, Body, parentId, TYPEOF parent  WHEN Sales_Offer__c THEN Inventory__c, Agency__c,
                                                    Customer_Email__c, Customer_Name__c, Created_by_Batch__c	
                                                    WHEN Customer_Unit__c THEN Sales_Booking__c END from Attachment where Id in : attchIdSet];
            
       
        for(Attachment attch  : lstAttachmentToBeSynced){
            Customer_Unit__c tempCU = new Customer_Unit__c();
            tempCU.Id = attch.ParentId;
            tempCU.Notice_Generated_Date__c = System.now();
            lstCU.add(tempCU);
            
            FileWrapper fileRec= new FileWrapper();
            fileRec.VersionData = attch.Body;
            fileRec.fileName = attch.Name;
            fileRec.fileExtension = attch.Name.split('\\.')[1];
            fileRec.fileBody = attch.Body;
            fileRec.DocType = documentType;
            fileRec.fileType = attch.Name.split('\\.')[1];
            
            String recId = attch.ParentId;
            String objName = attch.parentId.getSObjectType().getDescribe().getName();
            
            String token                           = getAccessToken();
            sharePointCreds                        = Sharepoint_Credentials__mdt.getInstance('SP_02');
            String folderPath                      = sharePointCreds.Folder_Path__c;
            String fileName                        = '';
            List<Document__c> documentList        = new List<Document__c>();
            String extn                            = '';
            string contentType                     = '';
            String folderPathValue                 = folderPath.replace(' ', '%20');
            Map<String,object> responseMap         = new Map<String,object>();
            String ServerRelativeUrl               = '';
            Map<String,Object> responseRelativeUrl = new Map<String,Object>();
            String completeUrl;
            if(fileRec != null){
                if(fileRec.PathOnClient != null){
                    fileName                        = fileRec.PathOnClient.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                    extn                            = fileRec.fileExtension;//fileRec.PathOnClient.substringAfter('.');
                    contentType                     = ContentType(extn);     
                }
                else{
                    fileName                        = fileRec.fileName.replace(' ','%20'); // + '.' + fileRec.FileExtension;
                    extn                            = fileRec.fileExtension;
                    contentType                     = ContentType(extn);   
                }
                
                system.debug('filename '+fileRec.fileExtension);
                HttpRequest req = new HttpRequest(); 
                system.debug('file base64 > '+fileRec.VersionData);
                system.debug('file base64 > '+fileRec.fileBody);
                req.setEndpoint(sharePointCreds.Sharepoint_Base_URL__c+'/'+sharePointCreds.Sharepoint_Site_URL__c+'/GetFolderByServerRelativeUrl(\'/'+folderPathValue+'\')/Files/add(url=\''+fileName+'\',overwrite=true)');
                req.setMethod('POST'); 
                req.setHeader('Authorization','Bearer ' + token);
                req.setHeader('Content-type', contentType);
                req.setHeader('accept', 'application/json;odata=verbose');
                Http http = new Http();
                if(fileRec.VersionData != null)
                    req.setBodyAsBlob(fileRec.VersionData);
                else
                    req.setBodyAsBlob(fileRec.fileBody);
                string DocType ='';
                if(fileRec.DocType != null)
                    DocType =fileRec.DocType;
                else
                    DocType =fileRec.fileType;
                HTTPResponse response       = http.send(req);
                if(response.getStatusCode() == 200){
                    String baseUrl;
                    System.debug('Body '+response.getBody());
                    responseMap =(Map<String,object>)JSON.deserializeUntyped(response.getBody());
                    ServerRelativeUrl      = JSON.serialize(responseMap.get('d'));
                    responseRelativeUrl    = (Map<String,Object>)JSON.deserializeUntyped(ServerRelativeUrl);
                    baseUrl                = sharePointCreds.Sharepoint_Base_URL__c + '';
                    completeUrl            = baseUrl + String.valueOf(responseRelativeUrl.get('ServerRelativeUrl'));
                    System.debug('completeUrl ::::: ' + completeUrl);
                    System.debug('objName ::::: '+ objName);
                    // system.debug('docId ::::: '+ docId);
                    system.debug('responseRelativeUrl ::::: '+ responseRelativeUrl);
                    Document__c doc = new Document__c();
                   
                    if(responseRelativeUrl != null ){
                        doc.Unique_Id__c  = string.valueOf(responseRelativeUrl.get('UniqueId'));
                    }
                    doc.File_URL__c         = completeUrl;
                    
                   if(documentType == 'Customer_Unit__c'){
                        doc.Customer_Unit__c    = recId;
                        doc.Document_Type__c    = mapCU.get(attch.parentId).Notice_Type__c;
                    }
                    
                    doc.FileExtension__c    = extn != null ? extn : '';
                    
                    documentList.add(doc);
                }else{
                    system.debug('Response : '+ response.getBody());
                }
            }
            if(documentList.size()>0){
                insert documentList;
                system.debug('document > '+documentList[0]);
            }
        }
		
        if(lstCU.size() > 0){
            update lstCU;
        }
        
        if(lstAttachmentToBeSynced != null && lstAttachmentToBeSynced.size() > 0 && deleteAttachments){
            Database.delete(lstAttachmentToBeSynced);
        }
    }
    
    @AuraEnabled
    public static FileDataResponse GetSPFileUsingFileId(string recordId){ 
        FileDataResponse data = getSharepointFileByUniqueId(recordId);
        return data;
    }
    
    public static FileDataResponse getSharepointFileByDocumentId(Id recordId){
        FileDataResponse data   = new FileDataResponse();
        Document__c document = [SELECT Id, File_URL__c, Document_Type__c, FileExtension__c FROM Document__c 
                                WHERE ID =: recordId];
        List<String> documentSet = document.File_URL__c.split('/');
        String token                           = getAccessToken();
        sharePointCreds                        = Sharepoint_Credentials__mdt.getInstance('SP_02');
        String folderPath                      = sharePointCreds.Folder_Path__c;
        String fileName                        = '';
        String extn                            = document.FileExtension__c;
        String contentType                     = ContentType(extn);
        String folderPathValue                 = folderPath.replace(' ', '%20');
        
        if (!documentSet.isEmpty()) {
            fileName = documentSet[documentSet.size() - 1];
            System.debug('fileName: ' + fileName);
            fileName        = fileName.replace(' ', '%20');
            HttpRequest req = new HttpRequest();
            req.setEndpoint(sharePointCreds.Sharepoint_Base_URL__c+'/'+sharePointCreds.Sharepoint_Site_URL__c+'/GetFolderByServerRelativeUrl(\'/'+folderPathValue+'\')/Files(\''+fileName+'\')/$value');
            req.setMethod('GET'); 
            req.setHeader('Authorization','Bearer ' + token);
            req.setHeader('accept', 'application/json;odata=verbose');
            Http http = new Http();
            HTTPResponse response       = http.send(req);
            if(response.getStatusCode() == 200){
                data.Content            = EncodingUtil.Base64Encode(response.getBodyAsBlob());
                data.ContentType        = contentType;
                data.FileName           = fileName.substringBefore('.').replace('%20',' ');
                system.debug(data.content);
            }else{
                data = null;
            }
        }
        return data;
    }
    
    //Added by kraishma to retrieve based on unique ID
    public static FileDataResponse getSharepointFileByUniqueId(Id recordId){
        FileDataResponse data   = new FileDataResponse();
        Document__c document = [SELECT Id, File_URL__c, Document_Type__c, FileExtension__c,Unique_Id__c,Synced_from_Broker_Portal__c FROM Document__c 
                                WHERE ID =: recordId];
        List<String> documentSet = document.File_URL__c.split('/');
        String token                           = getAccessToken();
        sharePointCreds                        = Sharepoint_Credentials__mdt.getInstance('SP_02');
        String folderPath                      = sharePointCreds.Folder_Path__c;
        String fileName                        = '';
        String extn                            = document.FileExtension__c;
        String contentType                     = ContentType(extn);
        //String folderPathValue                 = folderPath.replace(' ', '%20');
		String uniqueId                        = document.Unique_Id__c;
        Boolean syncedFromBrokerCheck          = document.Synced_from_Broker_Portal__c;
        
        if (!documentSet.isEmpty()) {
            fileName = documentSet[documentSet.size() - 1];
            System.debug('fileName: ' + fileName);
            fileName        = fileName.replace(' ', '%20');
            HttpRequest req = new HttpRequest();
            req.setEndpoint(sharePointCreds.Sharepoint_Base_URL__c+'/'+sharePointCreds.Sharepoint_Site_URL__c+'/GetFileById(\''+uniqueId+'\')/$value');
            req.setMethod('GET'); 
            req.setHeader('Authorization','Bearer ' + token);
            req.setHeader('accept', 'application/json;odata=verbose');
            Http http = new Http();
            HTTPResponse response       = http.send(req);
            if(response.getStatusCode() == 200){
                data.Content            = syncedFromBrokerCheck ? response.getBody() : EncodingUtil.Base64Encode(response.getBodyAsBlob());
                data.ContentType        = contentType;
                data.FileName           = fileName.substringBefore('.').replace('%20',' ');
                system.debug(data.content);
            }else{
                data = null;
            }
        }
        return data;
    }
    
    /**
* @description retrieve Content Type based on Content Version
*
* @param fileType {string} extension of the file
* @returns {string} content type that will be used in API request as header
*/
    public static string ContentType(string fileType)
    {
        switch on fileType.toLowerCase()
        {
            when 'docx'
            {
                return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
            }
            when 'csv'
            {
                return 'application/vnd.ms-excel';
            }
            when 'wav'
            {
                return 'audio/wav';
            }
            when 'wmv'
            {
                return 'video/x-ms-wmv';
            }
            when 'mp3'
            {
                return 'audio/mpeg';
            }
            when 'mp4'
            {
                return 'video/mp4';
            }
            when 'png'
            {
                return 'image/png';
                
            }
            when 'pdf'
            {
                return 'application/pdf';
                
            }
            when 'txt'
            {
                return 'text/plain';
                
            }
            when else {
                return 'image/jpeg';
            }
        }
    }

    public static String getExtension(String contentType) {
        Map<String, String> contentTypeToExtension = new Map<String, String>{
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document' => 'docx',
            'application/vnd.ms-excel' => 'csv',
            'audio/wav' => 'wav',
            'video/x-ms-wmv' => 'wmv',
            'audio/mpeg' => 'mp3',
            'video/mp4' => 'mp4',
            'image/png' => 'png',
            'application/pdf' => 'pdf',
            'text/plain' => 'txt',
                'text/csv' => 'csv',
                'image/jpeg' => 'jpeg'
            // Add more mappings as needed
        };
        if(contentType != null && contentTypeToExtension.containsKey(contentType)) {
            return contentTypeToExtension.get(contentType);
        } else {
            // Default extension if content type is unknown
            return 'jpeg';
        }
    }
    
    public class fileWrapper{
        public Blob   VersionData; //input request attribute
        public String PathOnClient; //input request attribute
        public String  DocType;
        public Id     documentId;  //output response attribute
        public String fileName; //input request attribute - fileName should have something like Unit_Name_Customer_Name_FileType_Name
        public String fileExtension; //input request attribute
        public Blob   fileBody; //input request attribute
        public String fileType; //input request attribute
        public Boolean sentFromBrokerPortal; // input for broker portal
    }
    
    public class FileDataResponse{
        @AuraEnabled
        public string Content{ get; set; }
        @AuraEnabled
        public string ContentType{ get; set; }
        @AuraEnabled
        public string FileName{ get; set; }
        @AuraEnabled
        public string ApiStatus{ get; set; }
    }
    
}