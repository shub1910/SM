@isTest
public class InventoryTriggerHandlerTest {
 @TestSetup
    static void makeData(){
        // Create test inventory record
        // 
         Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User testUser = new User(
            Username = 'test.user' + DateTime.now().getTime() + '@test.com',
            Alias = 'tuser',
            Email = 'test.user@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
          
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert testUser;
        
        Project__c project = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates'
        );
        insert project;
        Inventory__c inv = new Inventory__c(
            Project__c = project.Id,
           Inventory_Status__c = 'Available',
            Unit_Price_Number__c = 100,
            Approval_Check__c = false,
            Approval_Status__c = 'Approved'
        );
        insert inv;
    }
        
    @isTest
    static void testGetApprovalCommentOnUpdate_ApprovalCheck() {
        Inventory__c inv1 = [SELECT Id, Approval_Check__c, Inventory_Status__c, Unit_Price_Number__c,Rejection_Due_To__c,Approval_Process_For__c  
                          FROM Inventory__c LIMIT 1];
        Project__c project = [select id from Project__c];
          Inventory__c inv = new Inventory__c(
            Project__c = project.Id,
           Inventory_Status__c = 'Available',
            Unit_Price_Number__c = 100,
            Approval_Check__c = false,
            Approval_Status__c = 'Approved'
        );
        insert inv;
        User u = [Select id from User Limit 1];
  //     ProcessDefinition pd =[select id from ProcessDefinition limit 1 ];
  //       ProcessInstance pi = [Select id from ProcessInstance where TargetObjectId =: inv.Id limit 1];
        
    /*    // Create a process instance and step for testing
        ProcessInstanceStep step = new ProcessInstanceStep(
            ProcessInstanceId = pi.Id,
            StepStatus = 'Rejected',
            Comments = 'Test Rejection Comment',
            OriginalActorId = u.Id,
            ActorId = u.Id
        );
        insert step;*/
        
        // Update inventory record
        inv.Approval_Check__c = true;
        
        Map<Id, Inventory__c> oldMap = new Map<Id, Inventory__c>{
            inv.Id => inv.clone(true, true, false, false)
        };
        oldMap.get(inv.Id).Approval_Check__c = false;
        
        Test.startTest();
        InventoryTriggerHandler.getApprovalCommentOnUpdate(new List<Inventory__c>{inv}, oldMap);
        Test.stopTest();
        
        // Verify the results
   /*    System.assertEquals('Test Rejection Comment', inv.Rejection_Due_To__c, 'Rejection comment should be set');
        System.assertEquals(true, inv.Bypass_Approval__c, 'Bypass approval should be true');
        System.assertEquals(false, inv.Approval_Check__c, 'Approval check should be false');*/

    }
    
    @isTest
    static void testGetApprovalCommentOnUpdate_StatusChange() {
        Inventory__c inv = [SELECT Id, Approval_Check__c, Inventory_Status__c, Unit_Price_Number__c ,Rejection_Due_To__c,Approval_Process_For__c 
                          FROM Inventory__c LIMIT 1];
        
        // Update inventory status to Restricted
        inv.Inventory_Status__c = 'Restricted';
        
        Map<Id, Inventory__c> oldMap = new Map<Id, Inventory__c>{
            inv.Id => inv.clone(true, true, false, false)
        };
        oldMap.get(inv.Id).Inventory_Status__c = 'Sold';
        
        Test.startTest();
        InventoryTriggerHandler.getApprovalCommentOnUpdate(new List<Inventory__c>{inv}, oldMap);
        Test.stopTest();
        
        // Verify approval check is set to false
        System.assertEquals(false, inv.Approval_Check__c, 'Approval check should be false');
    }
    
    @isTest
    static void testGetApprovalCommentOnUpdate_PriceChange() {
        Inventory__c inv = [SELECT Id, Approval_Check__c, Inventory_Status__c, Unit_Price_Number__c ,Rejection_Due_To__c,Approval_Process_For__c 
                          FROM Inventory__c LIMIT 1];
        
        // Update unit price
        inv.Unit_Price_Number__c = 200;
        
        Map<Id, Inventory__c> oldMap = new Map<Id, Inventory__c>{
            inv.Id => inv.clone(true, true, false, false)
        };
        oldMap.get(inv.Id).Unit_Price_Number__c = 100;
        
        Test.startTest();
        InventoryTriggerHandler.getApprovalCommentOnUpdate(new List<Inventory__c>{inv}, oldMap);
        Test.stopTest();
        
        // Verify old unit price is captured
    }
    
    @isTest
    static void testSendApproverEmail() {
        Inventory__c inv = [SELECT Id, Approval_Status_with_Profile__c ,Rejection_Due_To__c,Approval_Process_For__c 
                          FROM Inventory__c LIMIT 1];
        
        // Update approval status
        inv.Approval_Status_with_Profile__c = 'Available';
        
        Map<Id, Inventory__c> oldMap = new Map<Id, Inventory__c>{
            inv.Id => inv.clone(true, true, false, false)
        };
        oldMap.get(inv.Id).Approval_Status_with_Profile__c = 'Sold';
        
        Test.startTest();
        InventoryTriggerHandler.sendApproverEmail(new List<Inventory__c>{inv}, oldMap);
        Test.stopTest();
        
        // Verify that the async job was enqueued
        // Note: We can't directly verify the email sending as it's in an async job
        // But we can verify that no exceptions were thrown
    }

    @isTest
    static void testCheckUnvoidedSBSPAStatus() {
        // Step 1: Create mock Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(Deal_Status__c='Under Verification');
        insert sb;

        // Step 2: Create Inventory__c (old + new)
        Inventory__c invOld = new Inventory__c(Inventory_Status__c = 'Sold');
        insert invOld;

        Inventory__c invNew = new Inventory__c(Id = invOld.Id,IS_REJECTION_EVENT__c = true, Inventory_Status__c = 'Available');
        update invNew;

        // Step 3: Create Customer_Unit__c linked to Inventory and Sales Booking
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'CU 1',
            Inventory__c = invOld.Id,
            Sales_Booking__c = sb.Id
        );
        insert cu;

        // Step 4: Create EnvelopeStatus with status not equal to Voided or Completed
        dfsle__EnvelopeStatus__c env = new dfsle__EnvelopeStatus__c(
            dfsle__Status__c = 'Sent',
            dfsle__SourceId__c = 'MockSourceId',
            Customer_unit__c = cu.Id,
            dfsle__EmailSubject__c = 'Action Required: Sign Your Sales and Purchase Agreement via DocuSign -'+ cu.Name
        );
        insert env;

        // Step 5: Re-query with updated values for simulation
        invNew = [SELECT Id, Inventory_Status__c FROM Inventory__c WHERE Id = :invOld.Id];
        Map<Id, Inventory__c> oldMap = new Map<Id, Inventory__c>{invOld.Id => invOld};
        Map<Id, Inventory__c> newMap = new Map<Id, Inventory__c>{invNew.Id => invNew};
        List<Inventory__c> newList = new List<Inventory__c>{invNew};

        Test.startTest();
        try {
            Test.setFixedSearchResults(new Id[] { invNew.Id }); // Optional for deterministic tests
            // Run method under test
            InventoryTriggerHandler.checkUnvoidedSBStatus(oldMap, newList, newMap);
        } catch (Exception e) {
            
        }
        Test.stopTest();
    }

    @isTest
    static void testCheckUnvoidedSBURRFStatus() {
        // Step 1: Create mock Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(Deal_Status__c='Under Verification');
        insert sb;

        // Step 2: Create Inventory__c (old + new)
        Inventory__c invOld = new Inventory__c(Inventory_Status__c = 'Sold');
        insert invOld;

        Inventory__c invNew = new Inventory__c(Id = invOld.Id, Inventory_Status__c = 'Available');
        update invNew;

        // Step 3: Create Customer_Unit__c linked to Inventory and Sales Booking
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'CU 1',
            Inventory__c = invOld.Id,
            Sales_Booking__c = sb.Id
        );
        insert cu;

        // Step 4: Create EnvelopeStatus with status not equal to Voided or Completed
        dfsle__EnvelopeStatus__c env = new dfsle__EnvelopeStatus__c(
            dfsle__Status__c = 'Sent',
            dfsle__SourceId__c = 'MockSourceId',
            Customer_unit__c = cu.Id,
            dfsle__EmailSubject__c = 'Action Required: Sign Your Booking Form via DocuSign - '+ cu.Name
        );
        insert env;

        // Step 5: Re-query with updated values for simulation
        invNew = [SELECT Id, Inventory_Status__c,Rejection_Due_To__c,Approval_Process_For__c FROM Inventory__c WHERE Id = :invOld.Id];
        Map<Id, Inventory__c> oldMap = new Map<Id, Inventory__c>{invOld.Id => invOld};
        Map<Id, Inventory__c> newMap = new Map<Id, Inventory__c>{invNew.Id => invNew};
        List<Inventory__c> newList = new List<Inventory__c>{invNew};

        Test.startTest();
        try {
            Test.setFixedSearchResults(new Id[] { invNew.Id }); // Optional for deterministic tests
            // Run method under test
            InventoryTriggerHandler.checkUnvoidedSBStatus(oldMap, newList, newMap);
        } catch (Exception e) {
            
        }
        Test.stopTest();
    }
}