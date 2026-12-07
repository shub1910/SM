/*****************************************************************************************************************************************************
 * Date             Ver         Author              Description
 * 30-Dec-2025      1.1         Deepak Patil        Added Logic to capture the Signed date by SOL
 * 30-Dec-2025      1.2         Deepak Patil        Multiple Buyers Dynamic Signature Tag Code Fixes
 ******************************************************************************************************************************************************/
public without sharing class Batch_SendSPA_Documents_Docusign implements Database.Batchable<sObject>, Database.AllowsCallouts, Database.Stateful{
    public Id salesBookingId;
    public String documentType;
    public String tempID;
    String query;

    public Batch_SendSPA_Documents_Docusign(Id salesBookingId, String documentType, String tempID) {    
        this.documentType = documentType;
        this.salesBookingId = salesBookingId;
        this.tempID = tempID;
        this.query = 'SELECT Id,Name,Sales_Booking__c,SPA_Status__c,Sales_Booking__r.POA_Email__c,Sales_Booking__r.POA_Name__c ,'
        +'Project__r.Operating_Unit__r.SPA_Authorize_Signatory__c,Project__r.Operating_Unit__r.SPA_Authorize_Signatory_Email__c '
        +'FROM Customer_Unit__c WHERE Sales_Booking__c = \''+salesBookingId+'\'';
    }

    public Database.QueryLocator start(Database.BatchableContext bc){
        return Database.getQueryLocator(query);
    }

    public void execute (Database.BatchableContext bc, List<sObject> scope) {
        Integer Counter = 1;
        List<Customer_Unit__c> listCU = new List<Customer_Unit__c>();
        for(sObject itr : scope) {
            Customer_Unit__c objCU = (Customer_Unit__c)itr;
            string documentTypeforlikeQuery = '%'+documentType+'%';
            Set<Id> cuIds = new  Set<Id>();
            cuIds.add(objCU.Id);
            Id mySourceId = objCU.Id ;
        
            List<ContentDocumentLink> cdls = [SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, ContentDocument.FileType, ContentDocument.FileExtension, 
                ContentDocument.LatestPublishedVersionId, ContentDocument.LatestPublishedVersion.VersionData, ContentDocument.LatestPublishedVersion.Document_Type__c
                FROM ContentDocumentLink
                WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE : documentTypeforlikeQuery AND LinkedEntityId IN :cuIds
                ORDER BY SystemModstamp DESC LIMIT 1];
            
            dfsle.UUID templateId = dfsle.UUID.parse(tempID);
            dfsle.Document myDocument = dfsle.Document.fromTemplate( templateId, 'Apex Template');
            ContentVersion cv = [SELECT FileType, Title, ContentDocumentId FROM ContentVersion WHERE Id  =:cdls[0].ContentDocument.LatestPublishedVersionId LIMIT 1];

            myDocument.withReplacement(dfsle.Document.fromFile(cv));           
            List<dfsle.Recipient> recepients = new List<dfsle.Recipient>();
            recepients = getAllRecepientsFromSalesBooking(salesBookingId ,objCU.Sales_Booking__r.POA_Email__c,objCU.Sales_Booking__r.POA_Name__c,
            objCU.Project__r.Operating_Unit__r.SPA_Authorize_Signatory__c,
            objCU.Project__r.Operating_Unit__r.SPA_Authorize_Signatory_Email__c);
            System.debug('recepients: = '+recepients);

            EmailTemplate template = new EmailTemplate();
            system.debug('documentType: '+documentType);
            if(documentType == 'Generated URRF'){
                template = [SELECT Id, Name,HtmlValue,Body, Subject  FROM EmailTemplate WHERE DeveloperName = 'RC_Docusign' LIMIT 1 ];
            }else if(documentType.containsIgnoreCase('SPA')){
                template = [SELECT Id, Name,HtmlValue,Body, Subject  FROM EmailTemplate WHERE DeveloperName= 'SPA_DoCusign' LIMIT 1 ];
            }

            String Subject = template.Subject;
            Subject  = objCU.Name != null ? template.Subject.replace('{!Customer_Unit__c.Name}',objCU.Name) : template.Subject.replace('{!Customer_Unit__c.Name}','');

            system.debug('Subject: '+Subject);
            system.debug('template.Body: '+template.Body);

            //Added by Sujata
            Integer expiryDays = Integer.valueOf(Label.DocuSign_Envelope_Expiry_Days);
            dfsle.Notifications notifications = new dfsle.Notifications(true, 2, 1, true, expiryDays, 10, false);
            
            dfsle.Envelope dsEnvelope = dfsle.EnvelopeService.getEmptyEnvelope(new dfsle.Entity(mySourceId)).withDocuments(new List<dfsle.Document> { myDocument }).withEmail(Subject,template.Body).withRecipients(recepients).withNotifications(notifications);

           if(!System.Test.isRunningTest())  dsEnvelope = dfsle.EnvelopeService.sendEnvelope(dsEnvelope, true);
            System.debug('envelope sent: '+String.valueOf(dsEnvelope != null ? String.valueOf(dsEnvelope.docuSignId) : 'null'));
            Counter++;
            if(documentType.containsIgnoreCase('SPA')) { 
                objCU.SPA_Status__c = 'SPA Sent for Buyer Signature';
                listCU.add(objCU);
            }
        }
        if(!listCU.isEmpty()) {
            update listCU;
        }
        
        if(documentType.containsIgnoreCase('SPA')) {
            Sales_Booking__c objSB = new Sales_Booking__c (Id = salesBookingId,Deal_Status__c = 'SPA Generated - Execution in Progress', SPA_Status__c = 'SPA Sent for Buyer Signature', SPA_Is_Sent_Via__c = 'DocuSign',SPA_Send_Date_Time__c = System.now(),SPA_Send_To_buyer__c =true);
            update objSB;
        }

        if(documentType.containsIgnoreCase('URRF')) {   
            Sales_Booking__c objSB = new Sales_Booking__c (Id = salesBookingId, RC_Send__c = true);
            update objSB;
        }
    }
  
    public void finish(Database.BatchableContext bc) {
        System.debug('thedewbug_2: FINISHED ');
    }

    List<dfsle.Recipient> getAllRecepientsFromSalesBooking(Id salesBookingId, String strPAOMAIL, String strPOANAME, String strAUName, String strAUEmail){
        List<dfsle.Recipient> recepients = new List<dfsle.Recipient>();
        Integer count = 1;
        List<String> lstPurcherAnchors = Label.Purchaser_Anchor.split(',');

        if(String.isNotBlank(strPAOMAIL) && String.isNotBlank(strPOANAME) ) {
            dfsle.Tab signTabs = new dfsle.SignHereTab().withAnchor(new dfsle.Tab.Anchor(lstPurcherAnchors[count-1], false,false, 'right',  true,  true, 'pixels',  0,  0 ));
            dfsle.Recipient myRecipient1 = dfsle.Recipient.fromSource(strPOANAME, strPAOMAIL, null, ('Normal Signer '+count), null).withRoutingOrder(count).withTabs(new List<dfsle.Tab> {  signTabs});
            recepients.add(myRecipient1);    
            count++;
        } else {
            List<Buyer__c> buyers = [SELECT Id, Name,First_Name__c,Middle_Name__c,Last_Name__c, Email__c, Primary_Party__c, Emirates_ID__c, UAE_Residence__c, Buyer_Type__c, Buyer_Seq__c FROM Buyer__c WHERE Sales_Booking__c =:salesBookingId AND Email__c != null AND Status__c = 'Active' ORDER BY Primary_Party__c DESC];       
            if(buyers[0].Buyer_Type__c == 'Corporate') { 
                dfsle.Tab stampHereTab = new dfsle.SignHereTab().withStamp(new dfsle.SignHereTab.Stamp('stamp', null, null, null, null, null, null, null)).withAnchor(new dfsle.Tab.Anchor(Label.SPA_Corp_Buyer_Stamp.split(',')[0], false, false, 'right', true, true, 'pixels', 20, 0));
                //dfsle.Tab signTabsDev =  new dfsle.SignHereTab().withAnchor(new dfsle.Tab.Anchor(Label.SPA_Corp_Buyer_Stamp.split(',')[1], false, false, 'right', true, true, 'pixels', 20, 0 ));
                dfsle.Tab signTabsDev =  new dfsle.SignHereTab().withAnchor(new dfsle.Tab.Anchor(buyers[0].Buyer_Seq__c, false, false, 'right', true, true, 'pixels', 20, 0 ));
                recepients.add(dfsle.Recipient.fromSource(buyers[0].Name, buyers[0].Email__c, null, ('Normal Signer '+ count), null).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { stampHereTab,signTabsDev }));
                count++;
            } else {
                for (Buyer__c itr : buyers) {   
                    String buyername = String.isNotBlank(itr.First_Name__c)? itr.First_Name__c+' ':''; buyername +=  String.isNotBlank(itr.Middle_Name__c)? itr.Middle_Name__c+' ':''; buyername +=  String.isNotBlank(itr.Last_Name__c)? itr.Last_Name__c+' ':'';
                    //dfsle.Tab signTabs = new dfsle.SignHereTab().withAnchor(new dfsle.Tab.Anchor(lstPurcherAnchors[count-1], false,false, 'right',  true,  true, 'pixels',  0,  0));
                    dfsle.Tab signTabs = new dfsle.SignHereTab().withAnchor(new dfsle.Tab.Anchor(itr.Buyer_Seq__c, false,false, 'right',  true,  true, 'pixels',  0,  0));
                    dfsle.Recipient myRecipient1 = dfsle.Recipient.fromSource(buyername, itr.Email__c, null, ('Normal Signer '+ count), null).withRoutingOrder(count).withTabs(new List<dfsle.Tab> {  signTabs });
                    recepients.add(myRecipient1);
                    count++;
                }
            }
        }
        
        if(documentType.containsIgnoreCase('SPA')) {

            if(!Label.SPA_Sales_Admin.split(',').isEmpty()) {
                System.debug('Label.SPA_Sales_Admin.split()[1]=='+Label.SPA_Sales_Admin.split(',')[1]);
                dfsle.Tab myApproveTab = new dfsle.ApproveTab().withAnchor(new dfsle.Tab.Anchor(Label.Seller_Anchor, false, false, 'right', true, true, 'pixels', 30, 0)); 
                recepients.add(dfsle.Recipient.fromSource(Label.SPA_Sales_Admin.split(',')[0], Label.SPA_Sales_Admin.split(',')[1], null, ('SALES ADMIN'), null ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> {  myApproveTab}));
                count++;
            }

            if(!Label.SPA_Document_Control.split(',').isEmpty()) { 
                dfsle.Tab myApproveTabDev = new dfsle.ApproveTab().withAnchor(new dfsle.Tab.Anchor(Label.document_control_sign, false, false, 'right', true, true, 'pixels', 30, 0)); 
                System.debug('Label.SPA_Document_Control.split()[1]=='+Label.SPA_Document_Control.split(',')[1]);
                recepients.add(dfsle.Recipient.fromSource(Label.SPA_Document_Control.split(',')[0], Label.SPA_Document_Control.split(',')[1], null, ('DOCUMENT CONTROL'), null ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { myApproveTabDev }) );
                count++;
            }

            if(!Label.SPA_SOL.split(',').isEmpty()){
                dfsle.Tab stampHereTab = new dfsle.SignHereTab().withStamp(new dfsle.SignHereTab.Stamp('stamp', null, null, null, null, null, null, null)).withAnchor(new dfsle.Tab.Anchor(Label.SOL_Stam_Placeholder.split(',')[0], false, false, 'right', true, true, 'pixels', 20, 0));
                dfsle.Tab signTabsDev =  new dfsle.SignHereTab().withAnchor(new dfsle.Tab.Anchor(Label.SOL_Stam_Placeholder.split(',')[1], false, false, 'right', true, true, 'pixels', 20, 0 ));
                dfsle.Tab dateSignedTab =  new dfsle.DateSignedTab().withAnchor(new dfsle.Tab.Anchor(Label.SOL_Stam_Placeholder.split(',')[2], false, false, 'left', true, true, 'pixels', 0, 0 ));
                recepients.add(dfsle.Recipient.fromSource(Label.SPA_SOL.split(',')[0], Label.SPA_SOL.split(',')[1], null, ('FINAL AUTHORITY'), null).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { stampHereTab, signTabsDev, dateSignedTab }));
                count++;
            }
        }
        return recepients;
    }
}