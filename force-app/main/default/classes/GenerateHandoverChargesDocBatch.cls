public without sharing class GenerateHandoverChargesDocBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
    
    private String query;
    private List<String> buIds;
    private List<String> cuIds;
    
    public GenerateHandoverChargesDocBatch(String query) {
        this.query = query;
    }
    
    public GenerateHandoverChargesDocBatch(List<String> buIds, List<String> cuIds) {
        if (buIds != null) {
            this.buIds = buIds;
            this.query = 'SELECT Id, (SELECT Id FROM Cases1__r), (SELECT Id FROM Cases__r) FROM Customer_Unit__c WHERE Building__c IN :buIds'
                + ' AND Status__c NOT IN (\'Cancelled\',\'Auto Cancelled\',\'URF Time Out\',\'Rejected\',\'Auto Rejected\',\'Timed Out\',\'Transferred\', \'Proof Of Payment Rejected\',\'KYC Rejected\',\'Token Payment Rejected\',\'Under Cancellation\')';
        } else if (cuIds != null) {
            this.cuIds = cuIds;
            this.query = 'SELECT Id, (SELECT Id FROM Cases1__r), (SELECT Id FROM Cases__r) FROM Customer_Unit__c WHERE Id IN :cuIds';
        }
    }
    
    //--New Constructor added by Suresh
    public GenerateHandoverChargesDocBatch(Set<Id> caseIds) {
    
        List<String> cuIdList = new List<String>();
    
        for (Customer_Unit__c cu : [
            SELECT Id
            FROM Customer_Unit__c
            WHERE Id IN (
                SELECT Existing_Customer_Unit__c
                FROM Case
                WHERE Id IN :caseIds
                  AND Existing_Customer_Unit__c != NULL
            )
        ]) {
            cuIdList.add(cu.Id);
        }
    
        if (!cuIdList.isEmpty()) {
            this.cuIds = cuIdList;
            this.query =
                'SELECT Id, (SELECT Id FROM Cases1__r), (SELECT Id FROM Cases__r) ' +
                'FROM Customer_Unit__c WHERE Id IN :cuIds';
        }
    }

    
    public Database.QueryLocator start(Database.BatchableContext BC) {
        if (String.isBlank(query)) {
            return Database.getQueryLocator(
                'SELECT Id FROM Customer_Unit__c WHERE Id = null'
            );
        }
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext BC, List<Customer_Unit__c> scope) {
        List<ContentVersion> cvs = new List<ContentVersion>();

        for (Customer_Unit__c cu : scope) {
            PageReference pdfPage = Page.propertyhandovernotice;
            pdfPage.getParameters().put('id', cu.Id);
            pdfPage.setRedirect(true);

            Blob pdfBlob = Test.isRunningTest() ? Blob.valueOf('Test PDF') : pdfPage.getContentAsPDF();

            cvs.add(new ContentVersion(
                Title = 'Handover Notice',
                PathOnClient = 'Handover Notice.pdf',
                VersionData = pdfBlob,
                Origin = 'C',
                Document_Type__c = 'Handover Notice'
            ));
        }

        insert cvs;

        Map<Id, ContentVersion> cvMap = new Map<Id, ContentVersion>(
            [SELECT ContentDocumentId FROM ContentVersion WHERE Id IN :cvs]
        );

        List<ContentDocumentLink> cdls = new List<ContentDocumentLink>();

        for (Integer i = 0; i < scope.size(); i++) {
            ContentDocumentLink linkToCU = new ContentDocumentLink(
                ContentDocumentId = cvMap.get(cvs[i].Id).ContentDocumentId,
                LinkedEntityId = scope[i].Id,
                ShareType = 'V',
                Visibility = 'AllUsers'
            );
            cdls.add(linkToCU);

            for (Case cs : scope[i].Cases1__r) {
                cdls.add(new ContentDocumentLink(
                    ContentDocumentId = cvMap.get(cvs[i].Id).ContentDocumentId,
                    LinkedEntityId = cs.Id,
                    ShareType = 'V',
                    Visibility = 'AllUsers'
                ));
            }

            for (Case cs : scope[i].Cases__r) {
                cdls.add(new ContentDocumentLink(
                    ContentDocumentId = cvMap.get(cvs[i].Id).ContentDocumentId,
                    LinkedEntityId = cs.Id,
                    ShareType = 'V',
                    Visibility = 'AllUsers'
                ));
            }
        }

        insert cdls;
    }

    public void finish(Database.BatchableContext BC) {
        // Nothing to do
    }
}