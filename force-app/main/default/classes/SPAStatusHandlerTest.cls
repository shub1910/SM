@isTest
public class SPAStatusHandlerTest {
	 @testSetup
    static void setupTestData() {
        
        // Create test Sales_Booking__c records
      	Sales_Booking__c salesBooking = new Sales_Booking__c(
            URRF_Signed__c = true,
            Deal_status__c = 'Under Verification',
            SPA_Signed_by_Buyer__c = false,
            SPA_Signed_by_Buyer_Date__c = null,
            SPA_Singed_by_Sales_Admin__c = false,
            SPA_Singed_by_Sales_Admin_Date__c = null,
            SPA_verified_by_document_control__c = false,
            SPA_verified_by_document_control_Date__c = null,
            SPA_Signed_by_Final_Authority__c = false,
            SPA_Signed_by_Final_Authority_Date__c = null
        );
       	insert salesBooking;

        // Create test Customer_Unit__c records
        List<Customer_Unit__c> customerUnits = new List<Customer_Unit__c>{
            new Customer_Unit__c(Name = 'Test Unit 1', Sales_Booking__c= salesBooking.id),
            new Customer_Unit__c(Name = 'Test Unit 2', Sales_Booking__c =salesBooking.id)
        };
        insert customerUnits;
        
        List<Agency__c> agencyList = new List<Agency__c>{
            new Agency__c(Name = 'Test Agency 1'),
            new Agency__c(Name = 'Test Agency 2')
        };
        insert agencyList;

        // Create test dfsle__EnvelopeStatus__c records
        List<dfsle__EnvelopeStatus__c> envelopes = new List<dfsle__EnvelopeStatus__c>{
            new dfsle__EnvelopeStatus__c(
                dfsle__SourceId__c = customerUnits[0].Id,
                dfsle__EmailSubject__c = 'Sales and Purchase Agreement',
                dfsle__Status__c = 'Sent',
                Customer_Unit__c = customerUnits[0].Id
            ),
            new dfsle__EnvelopeStatus__c(
                dfsle__SourceId__c = customerUnits[1].Id,
                dfsle__EmailSubject__c = 'Booking Form',
                dfsle__Status__c = 'Completed',
                Customer_Unit__c = customerUnits[1].Id
            ),
            new dfsle__EnvelopeStatus__c(
                dfsle__SourceId__c = agencyList[0].Id,
                dfsle__EmailSubject__c = 'Agency Agreement',
                dfsle__Status__c = 'Completed',
                Agency__c = agencyList[0].Id
            )
        };
        insert envelopes;
    }

    @isTest
    static void testHandleEnvelopeInsertion() {
        Customer_Unit__c cusmunit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        dfsle__Envelope__c doc = new dfsle__Envelope__c();
        insert doc;
        // Prepare test data
        List<dfsle__EnvelopeStatus__c> envelopes = [SELECT Id, Customer_Unit__c,Agency__c, dfsle__SourceId__c, dfsle__DocuSignId__c FROM dfsle__EnvelopeStatus__c];
        envelopes[0].dfsle__DocuSignId__c = 'TestDocuSignId1';
        envelopes[0].Docusign_Envelope__c = doc.Id;
		
        // Create recipient statuses
    List<dfsle__RecipientStatus__c> recipients = new List<dfsle__RecipientStatus__c>{
        new dfsle__RecipientStatus__c(
            dfsle__Email__c = 'salesadmin@example.com',
            dfsle__Status__c = 'Sent',
            dfsle__RoutingOrder__c = 1,
            dfsle__EnvelopeStatus__c = envelopes[0].Id
        ),
        new dfsle__RecipientStatus__c(
            dfsle__Email__c = 'documentcontrol@example.com',
            dfsle__Status__c = 'Completed',
            dfsle__RoutingOrder__c = 2,
            dfsle__EnvelopeStatus__c = envelopes[0].Id
        ),
        new dfsle__RecipientStatus__c(
            dfsle__Email__c = 'sol@example.com',
            dfsle__Status__c = 'Completed',
            dfsle__RoutingOrder__c = 3,
            dfsle__EnvelopeStatus__c = envelopes[0].Id
        )
    };
    insert recipients;
	 Map<String, String> recipientRoles = new Map<String, String>{
            'salesadmin@example.com' => 'SALES ADMIN',
            'documentcontrol@example.com' => 'DOCUMENT CONTROL'
        };
            
        // Execute method
        Test.startTest();
        SPAStatusHandler handler = new SPAStatusHandler();
        handler.handleEnvelopeInsertion(envelopes);
        Test.stopTest();

    }
    
    @isTest
    static void testHandleEnvelopeInsertionAgency() {
        Agency__c agency = [SELECT Id FROM Agency__c LIMIT 1];
        dfsle__Envelope__c doc = new dfsle__Envelope__c();
        insert doc;
        // Prepare test data
        List<dfsle__EnvelopeStatus__c> envelopes = [SELECT Id, Customer_Unit__c, Agency__c, dfsle__SourceId__c, dfsle__DocuSignId__c FROM dfsle__EnvelopeStatus__c];
        envelopes[0].dfsle__DocuSignId__c = 'TestDocuSignId1';
        envelopes[0].Docusign_Envelope__c = doc.Id;
		
        // Create recipient statuses
    List<dfsle__RecipientStatus__c> recipients = new List<dfsle__RecipientStatus__c>{
        new dfsle__RecipientStatus__c(
            dfsle__Email__c = 'salesadmin@example.com',
            dfsle__Status__c = 'Sent',
            dfsle__RoutingOrder__c = 1,
            dfsle__EnvelopeStatus__c = envelopes[0].Id
        ),
        new dfsle__RecipientStatus__c(
            dfsle__Email__c = 'documentcontrol@example.com',
            dfsle__Status__c = 'Completed',
            dfsle__RoutingOrder__c = 2,
            dfsle__EnvelopeStatus__c = envelopes[0].Id
        ),
        new dfsle__RecipientStatus__c(
            dfsle__Email__c = 'sol@example.com',
            dfsle__Status__c = 'Completed',
            dfsle__RoutingOrder__c = 3,
            dfsle__EnvelopeStatus__c = envelopes[0].Id
        )
    };
    insert recipients;
	 Map<String, String> recipientRoles = new Map<String, String>{
            'salesadmin@example.com' => 'AGENCY SIGN',
            'documentcontrol@example.com' => 'DOCUMENT CONTROL'
        };
            
        // Execute method
        Test.startTest();
        SPAStatusHandler handler = new SPAStatusHandler();
        handler.handleEnvelopeInsertion(envelopes);
        Test.stopTest();

    }

    @isTest
    static void testHandleEnvelopeStatusChanges() {
        Customer_Unit__c cusmunit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        // Prepare test data
        List<dfsle__EnvelopeStatus__c> envelopes = [SELECT Id, dfsle__EmailSubject__c, dfsle__Status__c, Customer_Unit__c FROM dfsle__EnvelopeStatus__c];
		
        List<dfsle__RecipientStatus__c> recipients = new List<dfsle__RecipientStatus__c>{
        new dfsle__RecipientStatus__c(
            dfsle__Email__c = 'salesadmin@example.com',
            dfsle__Status__c = 'Sent',
            dfsle__RoutingOrder__c = 1,
            dfsle__EnvelopeStatus__c = envelopes[0].Id
        ),
        new dfsle__RecipientStatus__c(
            dfsle__Email__c = 'documentcontrol@example.com',
            dfsle__Status__c = 'Completed',
            dfsle__RoutingOrder__c = 2,
            dfsle__EnvelopeStatus__c = envelopes[0].Id
        ),
        new dfsle__RecipientStatus__c(
            dfsle__Email__c = 'sol@example.com',
            dfsle__Status__c = 'Completed',
            dfsle__RoutingOrder__c = 3,
            dfsle__EnvelopeStatus__c = envelopes[0].Id
        )
    };
    insert recipients;
	 Map<String, String> recipientRoles = new Map<String, String>{
            'salesadmin@example.com' => 'SALES ADMIN',
            'documentcontrol@example.com' => 'DOCUMENT CONTROL'
        };
        // Execute method
        Test.startTest();
        SPAStatusHandler handler = new SPAStatusHandler();
        handler.handleEnvelopeStatusChanges(envelopes);
        Test.stopTest();

        // Assert results
        List<Customer_Unit__c> updatedUnits = [SELECT Id, URF_Signed_Received__c FROM Customer_Unit__c];
        System.assertEquals(true, updatedUnits[1].URF_Signed_Received__c, 'URF_Signed_Received__c should be updated to true.');
    }
    
    
    @isTest
    static void testHandleEnvelopeInsertionFGR() {
        // Create FGR record
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c();
        insert fgr;
    
        dfsle__Envelope__c doc = new dfsle__Envelope__c(dfsle__DocuSignId__c = 'TestFGRDoc');
        insert doc;
    
        dfsle__EnvelopeStatus__c env = new dfsle__EnvelopeStatus__c(
            dfsle__SourceId__c = fgr.Id,
            dfsle__EmailSubject__c = 'FGR Agreement',
            dfsle__Status__c = 'Completed',
            Fixed_Guaranteed_Returns__c = null,
            dfsle__DocuSignId__c = 'TestFGRDoc'
        );
        insert env;
    
        Test.startTest();
        new SPAStatusHandler().handleEnvelopeInsertion(new List<dfsle__EnvelopeStatus__c>{ env });
        Test.stopTest();
    
        dfsle__EnvelopeStatus__c updatedEnv = [SELECT Fixed_Guaranteed_Returns__c, Docusign_Envelope__c FROM dfsle__EnvelopeStatus__c WHERE Id = :env.Id];
        System.assertNotEquals(null, updatedEnv.Fixed_Guaranteed_Returns__c);
        System.assertNotEquals(null, updatedEnv.Docusign_Envelope__c);
    }
    
    @isTest
    static void testHandleVoidURRFInventoryUpdate() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
    
        Inventory__c inv = new Inventory__c(Unit_Code__c = 'INV4894581', Inventory_Status__c = 'URRF Voiding In Progress');
        insert inv;
    
        Customer_Unit__c cu = new Customer_Unit__c(Name = 'CU Void Test', Inventory__c = inv.Id, Sales_Booking__c = sb.Id);
        insert cu;
    
        dfsle__EnvelopeStatus__c env = new dfsle__EnvelopeStatus__c(
            dfsle__SourceId__c = cu.Id,
            dfsle__EmailSubject__c = 'Booking Form',
            dfsle__Status__c = 'Voided',
            Customer_Unit__c = cu.Id
        );
        insert env;
    
        Test.startTest();
        new SPAStatusHandler().handleEnvelopeStatusChanges(new List<dfsle__EnvelopeStatus__c>{ env });
        Test.stopTest();
    }
    
    @isTest
    static void testAllUnitsSignedURF() {
        List<Customer_Unit__c> cus = [SELECT Id, URF_Signed_Received__c FROM Customer_Unit__c];
        cus[0].URF_Signed_Received__c = true;
        cus[1].URF_Signed_Received__c = true;
        update cus;
    
        Test.startTest();
        SPAStatusHandler handler = new SPAStatusHandler();
        Boolean result = handler.allUnitsSignedURF(cus);
        Test.stopTest();
    
        System.assertEquals(true, result);
    }

  /*  @isTest
    static void testProcessDelayedStatusChanges() {
        Customer_Unit__c cusmunit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        // Prepare test data
        Set<Id> envelopeIds = new Set<Id>();
        for (dfsle__EnvelopeStatus__c envelope : [SELECT Id FROM dfsle__EnvelopeStatus__c]) {
            envelopeIds.add(envelope.Id);
        }

        // Execute method
        Test.startTest();
        SPAStatusHandler handler = new SPAStatusHandler();
        handler.processDelayedStatusChanges(envelopeIds);
        Test.stopTest();

        // Assert results
        List<Sales_Booking__c> updatedBookings = [SELECT Id, URRF_Signed__c, Deal_status__c FROM Sales_Booking__c];
        System.assertEquals('Under Verification', updatedBookings[0].Deal_status__c, 'Deal_status__c should be updated to Under Verification.');
    }

    @isTest
    static void testAllUnitsSignedURF() {
        // Prepare test data
        List<Customer_Unit__c> customerUnits = [SELECT Id, URF_Signed_Received__c FROM Customer_Unit__c];
        customerUnits[0].URF_Signed_Received__c = true;
        customerUnits[1].URF_Signed_Received__c = true;

        // Execute method
        Test.startTest();
        SPAStatusHandler handler = new SPAStatusHandler();
        Boolean result = handler.allUnitsSignedURF(customerUnits);
        Test.stopTest();

        // Assert results
        System.assertEquals(true, result, 'All units should have URF_Signed_Received__c set to true.');
    }*/
}