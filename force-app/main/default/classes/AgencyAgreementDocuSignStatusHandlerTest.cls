@isTest
private class AgencyAgreementDocuSignStatusHandlerTest {

    // Helper to generate unique strings
    private static String generateRandomString(Integer len) {
        final String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyz';
        String randStr = '';
        while (randStr.length() < len) {
           Integer idx = Math.mod(Math.abs(Crypto.getRandomInteger()), chars.length());
           randStr += chars.substring(idx, idx+1);
        }
        return randStr;
    }

    @isTest
    static void testAgencySignerStatusUpdate() {
        String uniqueId = generateRandomString(10);
        String uniqueDocuSignId = 'DOCUSIGN-' + uniqueId;
        
        // 1. Create Test Agency with Unique Data
        Agency__c testAgency = new Agency__c(
            Name = 'Test Agency ' + uniqueId,
            Email__c = 'test' + uniqueId + '@agency.com',
            Agreement_Status__c = 'Draft'
        );
        insert testAgency;

        // 2. Create CONFIG Envelope
        dfsle__Envelope__c configEnvelope = new dfsle__Envelope__c(
            dfsle__DocuSignId__c = uniqueDocuSignId
        );
        insert configEnvelope;

        // 3. Create CONFIG Recipient
        dfsle__Recipient__c configRecipient = new dfsle__Recipient__c(
            dfsle__Envelope__c = configEnvelope.Id, 
            dfsle__Role__c = 'Agency Signer 2',
            dfsle__Email__c = 'signer' + uniqueId + '@agency.com',
            dfsle__Sequence__c = 1
        );
        insert configRecipient;

        // 4. Create STATUS Envelope
        dfsle__EnvelopeStatus__c testEnvelopeStatus = new dfsle__EnvelopeStatus__c(
            dfsle__Status__c = 'Sent',
            Agency__c = testAgency.Id,
            dfsle__DocuSignId__c = uniqueDocuSignId,
            dfsle__EmailSubject__c = 'Agency Agreement ' + uniqueId
        );
        insert testEnvelopeStatus;

        // 5. Create Recipient Status
        dfsle__RecipientStatus__c recipientStatus = new dfsle__RecipientStatus__c(
            dfsle__EnvelopeStatus__c = testEnvelopeStatus.Id,
            dfsle__Status__c = 'Completed',
            dfsle__Email__c = 'signer' + uniqueId + '@agency.com', // Must match Config Email
            dfsle__Sequence__c = 1
        );
        
        Test.startTest();
        insert recipientStatus; 
        Test.stopTest();

        // 6. Verify Update
        Agency__c updatedAgency = [SELECT Id, Agreement_Status__c FROM Agency__c WHERE Id = :testAgency.Id];
        System.assertEquals('PENDING FOR STAMP', updatedAgency.Agreement_Status__c, 'Status should update for Agency Signer 2');
    }

    @isTest
    static void testAgencyStamperStatusUpdate() {
        String uniqueId = generateRandomString(10);
        String uniqueDocuSignId = 'DOCUSIGN-' + uniqueId;

        // 1. Create Test Agency
        Agency__c testAgency = new Agency__c(
            Name = 'Test Agency ' + uniqueId,
            Email__c = 'test' + uniqueId + '@agency.com',
            Agreement_Status__c = 'PENDING FOR MANAGEMENT SIGNATURE'
        );
        insert testAgency;

        // 2. Create CONFIG Envelope
        dfsle__Envelope__c configEnvelope = new dfsle__Envelope__c(
            dfsle__DocuSignId__c = uniqueDocuSignId
        );
        insert configEnvelope;

        // 3. Create CONFIG Recipient
        dfsle__Recipient__c configRecipient = new dfsle__Recipient__c(
            dfsle__Envelope__c = configEnvelope.Id,
            dfsle__Role__c = 'Agency Stamper 3',
            dfsle__Email__c = 'manager' + uniqueId + '@company.com',
            dfsle__Sequence__c = 2
        );
        insert configRecipient;

        // 4. Create STATUS Envelope
        dfsle__EnvelopeStatus__c testEnvelopeStatus = new dfsle__EnvelopeStatus__c(
            dfsle__Status__c = 'Sent',
            Agency__c = testAgency.Id,
            dfsle__DocuSignId__c = uniqueDocuSignId,
            dfsle__EmailSubject__c = 'Agency Agreement ' + uniqueId
        );
        insert testEnvelopeStatus;

        // 5. Create Recipient Status
        dfsle__RecipientStatus__c recipientStatus = new dfsle__RecipientStatus__c(
            dfsle__EnvelopeStatus__c = testEnvelopeStatus.Id,
            dfsle__Status__c = 'Completed',
            dfsle__Email__c = 'manager' + uniqueId + '@company.com',
            dfsle__Sequence__c = 2
        );
        
        Test.startTest();
        insert recipientStatus; 
        Test.stopTest();

        // 6. Verify Update
        Agency__c updatedAgency = [SELECT Id, Agreement_Status__c FROM Agency__c WHERE Id = :testAgency.Id];
        System.assertEquals('PENDING FOR MANAGEMENT SIGNATURE', updatedAgency.Agreement_Status__c, 'Status should update for Agency Stamper 3');
    }
}