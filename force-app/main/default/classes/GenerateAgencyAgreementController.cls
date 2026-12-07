public with sharing class GenerateAgencyAgreementController {

    public class AgreementResponse {
        @AuraEnabled public Id agencyId;
        @AuraEnabled public Boolean isCorporate;

        public AgreementResponse(Id agencyId, Boolean isCorporate) {
            this.agencyId = agencyId;
            this.isCorporate = isCorporate;
        }
    }

    @AuraEnabled
    public static AgreementResponse generateAgreement(Id agencyId) {
        Agency__c agency = [
            SELECT Id, RecordType.Name, Generate_Broker_Agreement__c
            FROM Agency__c
            WHERE Id = :agencyId
            LIMIT 1
        ];

        if (agency.Generate_Broker_Agreement__c) {
            throw new AuraHandledException('Agreement has already been generated.');
        }

        Boolean isCorporate = agency.RecordType.Name == 'Corporate';

        return new AgreementResponse(agency.Id, isCorporate);
    }
@AuraEnabled
public static Id saveAgreementDocument(Id agencyId, String vfPageName) {
    PageReference pdfPage;
    String agreementType;

    if (vfPageName == 'AgencyAgreement_Corporate') {
        pdfPage = ApexPages.Page.AgencyAgreement_Corporate;
        agreementType = 'AgencyAgreement_Corporate';
    } else if (vfPageName == 'AgencyAgreement_Individual') {
        pdfPage = ApexPages.Page.AgencyAgreement_Individual;
        agreementType = 'AgencyAgreement_Individual';
    } else {
        throw new AuraHandledException('Invalid VF page name: ' + vfPageName);
    }
    Agency__c agency = [SELECT Id, Name FROM Agency__c WHERE Id = :agencyId LIMIT 1];

    String safeAgencyName = agency.Name.replaceAll('[^a-zA-Z0-9 ]', '').trim();
    String fileName = agreementType + '_' + safeAgencyName + '.pdf';

    pdfPage.getParameters().put('id', agencyId);
    Blob pdfBlob;
    if (Test.isRunningTest()) {
        pdfBlob = Blob.valueOf('Mock PDF');
    } else {
        pdfBlob = pdfPage.getContentAsPDF();
    }

    ContentVersion cv = new ContentVersion(
        Title = agreementType + '_' + safeAgencyName,
        PathOnClient = fileName,
        VersionData = pdfBlob,
        FirstPublishLocationId = agencyId,
        Document_Type__c = 'Agency Agreement',
        isGeneratedByNintex__c = true
    );
    insert cv;

    update new Agency__c(
        Id = agencyId,
        Generate_Broker_Agreement__c = true,
        Agreement_Status__c = 'PENDING AGREEMENT (DOCUSIGN)',
        Agency_Registration_Date__c = System.now()
    );

    return cv.Id;
}

}