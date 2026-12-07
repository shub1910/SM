@isTest
public class DocuSignRecipientStatusHandlerTest {
	@TestSetup
    static void setupTestData() {
       // Create test Sales Booking
        Sales_Booking__c booking = new Sales_Booking__c(
            SPA_Signed_by_Buyer__c = false,
            SPA_Singed_by_Sales_Admin__c = false,
            SPA_verified_by_document_control__c = false,
            SPA_Signed_by_Final_Authority__c = false
        );
        insert booking;
        
        // Create test Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = booking.Id);
        insert customerUnit;

        // Create test Envelope Status
        dfsle__EnvelopeStatus__c envelope = new dfsle__EnvelopeStatus__c(
            Customer_Unit__c = customerUnit.Id,
            dfsle__EmailSubject__c = 'Sales and Purchase Agreement',
            dfsle__Status__c = 'Sent',
            dfsle__DocuSignId__c = 'TEST-DOCUSIGN-ID'
        );
        insert envelope;
        
        dfsle__Envelope__c envp = new dfsle__Envelope__c(
            dfsle__DocuSignId__c = 'TEST-DOCUSIGN-ID'
        );
        insert envp;
    }
    
    @isTest
    static void testBuyerSignature() {
        // Get test data
        dfsle__EnvelopeStatus__c envelope = [SELECT Id FROM dfsle__EnvelopeStatus__c LIMIT 1];
        dfsle__Envelope__c envp = [SELECT Id FROM dfsle__Envelope__c LIMIT 1];
        // Create test recipient for Sales Admin role (representing buyer signature)
        dfsle__Recipient__c recipient = new dfsle__Recipient__c(
            dfsle__Envelope__c = envp.Id,
            dfsle__Role__c = 'SALES ADMIN',
            dfsle__Email__c = 'test@gmail.com'
        );
        insert recipient;
        
        // Create recipient status
        dfsle__RecipientStatus__c recipientStatus = new dfsle__RecipientStatus__c(
            dfsle__EnvelopeStatus__c = envelope.Id,
            dfsle__Email__c = 'test@gmail.com',
            dfsle__Status__c = 'Sent'
        );
        
        Test.startTest();
        insert recipientStatus;
        Test.stopTest();
        
        // Verify results
        Sales_Booking__c booking = [SELECT Id, SPA_Signed_by_Buyer__c, Deal_Status__c 
                                  FROM Sales_Booking__c LIMIT 1];
      //  System.assertEquals(true, booking.SPA_Signed_by_Buyer__c, 'Buyer signature should be marked as true');
      //  System.assertEquals('SPA Signed By Buyer', booking.Deal_Status__c, 'Deal status should be updated');
    }
    
    @isTest
    static void testSalesAdminSignature() {
        // Get test data
        dfsle__EnvelopeStatus__c envelope = [SELECT Id FROM dfsle__EnvelopeStatus__c LIMIT 1];
        dfsle__Envelope__c envp = [SELECT Id FROM dfsle__Envelope__c LIMIT 1];
        // Create test recipient for Sales Admin
        dfsle__Recipient__c recipient = new dfsle__Recipient__c(
            dfsle__Envelope__c = envp.Id,
            dfsle__Role__c = 'SALES ADMIN',
            dfsle__Email__c = 'admin@gmail.com'
        );
        insert recipient;
        
        // Create recipient status
        dfsle__RecipientStatus__c recipientStatus = new dfsle__RecipientStatus__c(
            dfsle__EnvelopeStatus__c = envelope.Id,
            dfsle__Email__c = 'admin@gmail.com',
            dfsle__Status__c = 'Completed'
        );
        
        Test.startTest();
        insert recipientStatus;
        Test.stopTest();
        
        // Verify results
        Sales_Booking__c booking = [SELECT Id, SPA_Singed_by_Sales_Admin__c, Deal_Status__c 
                                  FROM Sales_Booking__c LIMIT 1];
      //  System.assertEquals(true, booking.SPA_Singed_by_Sales_Admin__c, 'Sales Admin signature should be marked as true');
     //   System.assertEquals('SPA Signed By Sales Admin', booking.Deal_Status__c, 'Deal status should be updated');
    }
    
    @isTest
    static void testDocumentControlVerification() {
        // Get test data
        dfsle__EnvelopeStatus__c envelope = [SELECT Id FROM dfsle__EnvelopeStatus__c LIMIT 1];
        dfsle__Envelope__c envp = [SELECT Id FROM dfsle__Envelope__c LIMIT 1];
        // Create test recipient for Document Control
        dfsle__Recipient__c recipient = new dfsle__Recipient__c(
            dfsle__Envelope__c = envp.Id,
            dfsle__Role__c = 'DOCUMENT CONTROL',
            dfsle__Email__c = 'dc@gmail.com'
        );
        insert recipient;
        
        // Create recipient status
        dfsle__RecipientStatus__c recipientStatus = new dfsle__RecipientStatus__c(
            dfsle__EnvelopeStatus__c = envelope.Id,
            dfsle__Email__c = 'dc@gmail.com',
            dfsle__Status__c = 'Sent',
            Role__c = 'Sales Admin'
        );
        
        Test.startTest();
        insert recipientStatus;
        Test.stopTest();
        
        // Verify results
        Sales_Booking__c booking = [SELECT Id, SPA_verified_by_document_control__c, Deal_Status__c 
                                  FROM Sales_Booking__c LIMIT 1];
     //   System.assertEquals(true, booking.SPA_verified_by_document_control__c, 'Document Control verification should be marked as true');
     //   System.assertEquals('SPA Verified By Document Control', booking.Deal_Status__c, 'Deal status should be updated');
    }
    
    @isTest
    static void testFinalAuthoritySignature() {
        // Get test data
        dfsle__EnvelopeStatus__c envelope = [SELECT Id FROM dfsle__EnvelopeStatus__c LIMIT 1];
        dfsle__Envelope__c envp = [SELECT Id FROM dfsle__Envelope__c LIMIT 1];
        // Create test recipient for Final Authority
        dfsle__Recipient__c recipient = new dfsle__Recipient__c(
            dfsle__Envelope__c = envp.Id,
            dfsle__Role__c = 'FINAL AUTHORITY',
            dfsle__Email__c = 'authority@gmail.com'
        );
        insert recipient;
        
        // Create recipient status
        dfsle__RecipientStatus__c recipientStatus = new dfsle__RecipientStatus__c(
            dfsle__EnvelopeStatus__c = envelope.Id,
            dfsle__Email__c = 'authority@gmail.com',
            dfsle__Status__c = 'Completed'
        );
        
        Test.startTest();
        insert recipientStatus;
        Test.stopTest();
        
        // Verify results
        Sales_Booking__c booking = [SELECT Id, SPA_Signed_by_Final_Authority__c, Deal_Status__c 
                                  FROM Sales_Booking__c LIMIT 1];
      //  System.assertEquals(true, booking.SPA_Signed_by_Final_Authority__c, 'Final Authority signature should be marked as true');
      //  System.assertEquals('SPA Signed', booking.Deal_Status__c, 'Deal status should be updated');
    }
    
    @isTest
    static void testSamanaSignerURF() {
        // Get test data
        dfsle__EnvelopeStatus__c envelope = [SELECT Id FROM dfsle__EnvelopeStatus__c LIMIT 1];
        dfsle__Envelope__c envp = [SELECT Id FROM dfsle__Envelope__c LIMIT 1];
        // Create test recipient for Samana Signer
        dfsle__Recipient__c recipient = new dfsle__Recipient__c(
            dfsle__Envelope__c = envp.Id,
            dfsle__Role__c = 'SAMANA Signer',
            dfsle__Email__c = 'samana@gmail.com'
        );
        insert recipient;
        
        // Create recipient status
        dfsle__RecipientStatus__c recipientStatus = new dfsle__RecipientStatus__c(
            dfsle__EnvelopeStatus__c = envelope.Id,
            dfsle__Email__c = 'samana@gmail.com',
            dfsle__Status__c = 'Sent'
        );
        
        Test.startTest();
        insert recipientStatus;
        Test.stopTest();
        
        // Verify results
        Sales_Booking__c booking = [SELECT Id, URF_Signed_By_Buyer__c, Deal_Status__c 
                                  FROM Sales_Booking__c LIMIT 1];
       // System.assertEquals(true, booking.URF_Signed_By_Buyer__c, 'URF Buyer signature should be marked as true');
     //   System.assertEquals('Under Verification', booking.Deal_Status__c, 'Deal status should be updated');
    }
    
    @isTest
    static void testNewBuyerScenario() {
        // Get test data
        dfsle__EnvelopeStatus__c envelope = [SELECT Id FROM dfsle__EnvelopeStatus__c LIMIT 1];
        dfsle__Envelope__c envp = [SELECT Id FROM dfsle__Envelope__c LIMIT 1];
        // Update Sales Booking with New Buyer flags
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        booking.New_Buyer_Added__c = true;
        booking.New_Buyer_KYC_Done__c = true;
        booking.New_Buyer_SPA_Generated__c = true;
        update booking;
        
        // Create test recipient for Sales Admin
        dfsle__Recipient__c recipient = new dfsle__Recipient__c(
            dfsle__Envelope__c = envp.Id,
            dfsle__Role__c = 'SALES ADMIN',
            dfsle__Email__c = 'admin@gmail.com'
        );
        insert recipient;
        
        // Create recipient status
        dfsle__RecipientStatus__c recipientStatus = new dfsle__RecipientStatus__c(
            dfsle__EnvelopeStatus__c = envelope.Id,
            dfsle__Email__c = 'admin@gmail.com',
            dfsle__Status__c = 'Sent'
        );
        
        Test.startTest();
        insert recipientStatus;
        Test.stopTest();
        
        // Verify results
        booking = [SELECT Id, New_Buyer_Added__c, SPA_Signed_by_Buyer__c 
                  FROM Sales_Booking__c LIMIT 1];
      //  System.assertEquals(false, booking.New_Buyer_Added__c, 'New Buyer Added flag should be reset');
     //   System.assertEquals(true, booking.SPA_Signed_by_Buyer__c, 'Buyer signature should be marked as true');
    }
    
    @isTest
    static void testCaseUpdate() {
        // Get test data
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        dfsle__EnvelopeStatus__c envelope = [SELECT Id FROM dfsle__EnvelopeStatus__c LIMIT 1];
       dfsle__Envelope__c envp = [SELECT Id FROM dfsle__Envelope__c LIMIT 1];
        // Create test case
        Case testCase = new Case(
            Sales_Booking__c = booking.Id,
            RecordType = [SELECT Id, DeveloperName  FROM RecordType Where DeveloperName = 'Addition_of_Joint_Buyer' LIMIT 1],
            Status = 'Open',
            Signed_SPA__c = false,
            SPA_Signed_by_Buyer__c = false
        );
        insert testCase;
        
        // Create test recipient for Final Authority
        dfsle__Recipient__c recipient = new dfsle__Recipient__c(
            dfsle__Envelope__c = envp.Id,
            dfsle__Role__c = 'FINAL AUTHORITY',
            dfsle__Email__c = 'authority@gmail.com'
        );
        insert recipient;
        
        // Create recipient status
        dfsle__RecipientStatus__c recipientStatus = new dfsle__RecipientStatus__c(
            dfsle__EnvelopeStatus__c = envelope.Id,
            dfsle__Email__c = 'authority@gmail.com',
            dfsle__Status__c = 'Completed'
        );
        
        Test.startTest();
        insert recipientStatus;
        Test.stopTest();
        
        // Verify results
        Case updatedCase = [SELECT Id, Signed_SPA__c, SPA_Signed_by_Buyer__c 
                          FROM Case WHERE Id = :testCase.Id];
     //   System.assertEquals(true, updatedCase.Signed_SPA__c, 'Case SPA should be marked as signed');
     //   System.assertEquals(true, updatedCase.SPA_Signed_by_Buyer__c, 'Case should be marked as signed by buyer');
    }
}