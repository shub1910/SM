public class GenerateFGRAgreementController {

    public class FGRAgreementResponse {
        @AuraEnabled public String fgrId;
        @AuraEnabled public Boolean isBusinessAccount;
        @AuraEnabled public Boolean hasFile;
        @AuraEnabled public String salesBookingId;
    }

   @AuraEnabled
public static FGRAgreementResponse getCustomerUnitsAndGenerateFGRAgreement(String salesBookingId) {

    FGRAgreementResponse resp = new FGRAgreementResponse();

    try {
        List<Fixed_Guaranteed_Returns__c> fgrList = [
            SELECT Id,
                   Sales_Booking__r.Project__r.Project_Code__c,
                   (SELECT Id FROM ContentDocumentLinks)
            FROM Fixed_Guaranteed_Returns__c
            WHERE Sales_Booking__c = :salesBookingId
            LIMIT 1
        ];

        if (fgrList.isEmpty()) {
            System.debug('No FGR records found for Sales Booking ID: ' + salesBookingId);
            return resp;
        }

        Fixed_Guaranteed_Returns__c fgr = fgrList[0];

        resp.fgrId = fgr.Id;
        resp.salesBookingId = salesBookingId;
        resp.hasFile = !fgr.ContentDocumentLinks.isEmpty();
        resp.isBusinessAccount = ![
            SELECT Id
            FROM Buyer__c
            WHERE Sales_Booking__c = :salesBookingId
            AND Buyer_Type__c = 'Corporate'
            LIMIT 1
        ].isEmpty();

        return resp;

    } catch (Exception e) {
        throw new AuraHandledException(e.getMessage());
    }
}

    @AuraEnabled
    public static String saveFGRAsDocument(String fgrId, String vfPageName) {

        try {
            Fixed_Guaranteed_Returns__c fgr = [
                SELECT Name, Sales_Booking__c
                FROM Fixed_Guaranteed_Returns__c
                WHERE Id = :fgrId
                LIMIT 1
            ];
            
            PageReference pdfPage = new PageReference('/apex/' + vfPageName);
            pdfPage.getParameters().put('id', fgrId);

            Blob pdfBlob = Test.isRunningTest()
                ? Blob.valueOf('Test PDF Content')
                : pdfPage.getContentAsPDF();

            ContentVersion cv = new ContentVersion(
                ContentLocation = 'S',
                PathOnClient   = vfPageName + '_' + fgr.Name + '.pdf',
                Title          = vfPageName + '_' + fgr.Name + '.pdf',
                Document_Type__c = 'Generated FGR Agreement',
                VersionData    = pdfBlob
            );
            insert cv;

            Id contentDocId = [
                SELECT ContentDocumentId
                FROM ContentVersion
                WHERE Id = :cv.Id
            ].ContentDocumentId;

            if ([
                SELECT COUNT()
                FROM ContentDocumentLink
                WHERE ContentDocumentId = :contentDocId
                AND LinkedEntityId = :fgrId
            ] == 0) {
                insert new ContentDocumentLink(
                    ContentDocumentId = contentDocId,
                    LinkedEntityId    = fgrId,
                    ShareType         = 'V',
                    Visibility        = 'AllUsers'
                );
            }
            
            update new Sales_Booking__c(
                Id = fgr.Sales_Booking__c,
                FGR_Agreement_Generated__c = true
            );

            return cv.Id;

        } catch (Exception e) {
            throw new AuraHandledException('Error saving PDF: ' + e.getMessage());
        }
    }
}