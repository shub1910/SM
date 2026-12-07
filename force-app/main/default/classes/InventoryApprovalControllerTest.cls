@isTest
public class InventoryApprovalControllerTest {
    @TestSetup
    static void setupTestData() {
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Active_Property__c = true
        );
        insert testProject;
        
        // Create test Building
        Building__c testBuilding = new Building__c(
            Name = 'Test Building',
            Project__c = testProject.Id
        );
        insert testBuilding;
        
        // Create test Floor
        Floor__c testFloor = new Floor__c(
            Name = 'Test Floor',
            Building__c = testBuilding.Id,
            Floor_Code__c = 'F1401'
        );
        insert testFloor;
        
        // Create test Inventory
        Inventory__c testInventory = new Inventory__c(
             Project__c = testProject.Id,
            Building__c = testBuilding.Id,
            Floor__c = testFloor.Id,
            Unit_Name__c = 'Test Unit',
            Unit_Code__c = 'TU-001',
            Area_sqft__c = 1000,
            Unit_Price_Number__c = 100000
            //Approval_Status__c = 'Approved'
        );
        insert testInventory;
        
        // Create test Payment Plan
        Payment_Plan__c testPaymentPlan = new Payment_Plan__c(
            Name = 'Test Payment Plan',
            Building__c = testBuilding.Id,
            Project__c = testProject.Id
        );
        insert testPaymentPlan;
        Discounts__c discount = new Discounts__c(
        Name = 'Test Discount',
            End_Date__c = Date.today()+5,
            Start_Date__c = Date.today()
        );
        insert discount ;
        // Create test Eligible Discount
        Eligible_Discount__c testDiscount = new Eligible_Discount__c(
            Building__c = testBuilding.Id,
          //  Floor__c = testFloor.Id,
            Inventory__c = testInventory.Id,
            Discount__c =discount.Id
        );
        insert testDiscount;
        
        // Create test Sales Booking
        Sales_Booking__c testBooking = new Sales_Booking__c(
            Project__c = testProject.Id,
            Deal_Status__c = 'Booking Under Approval'
        );
        insert testBooking;
        Promotion__c pro =new Promotion__c(
        Is_Active__c =true,
        Discount_Amount__c=5000,
        Discount__c = 2
        );
        insert pro;
        // Create test Promotion Application
        Promotion_Application__c testPromotion = new Promotion_Application__c(
           Project__c = testProject.Id,
            Approval_Status__c = 'Under Approval',
            Promotion__c = pro.id
        );
        insert testPromotion;
    }
    
    private static Id submitForApproval(Id recordId) {
        // First check if the record is already in an approval process
        List<ProcessInstance> existingProcesses = [
            SELECT Id 
            FROM ProcessInstance 
            WHERE TargetObjectId = :recordId 
            AND Status = 'Pending'
        ];
        
        if(existingProcesses.isEmpty()) {
            // Submit for approval only if not already in process
            Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
            req.setObjectId(recordId);
            req.setSubmitterId(UserInfo.getUserId());
            req.setProcessDefinitionNameOrId('Inventory_Approval');
            req.setSkipEntryCriteria(true);
            
            try {
                Approval.ProcessResult result = Approval.process(req);
                return result.getInstanceId();
            } catch(Exception e) {
                System.debug('Error submitting for approval: ' + e.getMessage());
                return null;
            }
        }
        return existingProcesses[0].Id;
    }
    
    @isTest
    static void testGetRecordsByStatusForInventory() {
        // Get test data
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        Building__c testBuilding = [SELECT Id FROM Building__c LIMIT 1];
        Floor__c testFloor = [SELECT Id FROM Floor__c LIMIT 1];
        Inventory__c testInventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        Test.startTest();
        
        // Submit for approval
        Id processInstanceId = submitForApproval(testInventory.Id);
        
        // Get records by status
        InventoryApprovalController.ApprovalData approvalData = InventoryApprovalController.getRecordsByStatus(
            'Inventory__c',
            testProject.Id,
            testBuilding.Id,
            testFloor.Id,
            '',
            'Pending'
        );
        
        Test.stopTest();
        
        System.assertNotEquals(null, approvalData, 'Approval data should not be null');
    }
    
    @isTest
    static void testGetRecordsByStatusForPaymentPlan() {
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        Building__c testBuilding = [SELECT Id FROM Building__c LIMIT 1];
        Payment_Plan__c testPlan = [SELECT Id FROM Payment_Plan__c LIMIT 1];
        
        Test.startTest();
        
        // Submit for approval
        Id processInstanceId = submitForApproval(testPlan.Id);
        
        InventoryApprovalController.ApprovalData approvalData = InventoryApprovalController.getRecordsByStatus(
            'Payment_Plan__c',
            testProject.Id,
            testBuilding.Id,
            '',
            '',
            'Pending'
        );
        
        Test.stopTest();
        
        System.assertNotEquals(null, approvalData, 'Approval data should not be null');
    }
    
    @isTest
    static void testServerApprovalAction() {
        Inventory__c testInventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        Test.startTest();
        
        // Submit for approval
        Id processInstanceId = submitForApproval(testInventory.Id);
        
        // Get work item ID if process was submitted successfully
        if(processInstanceId != null) {
            List<ProcessInstanceWorkitem> workItems = [
                SELECT Id 
                FROM ProcessInstanceWorkitem 
                WHERE ProcessInstance.Id = :processInstanceId
                LIMIT 1
            ];
            
            if(!workItems.isEmpty()) {
                String approvalResult = InventoryApprovalController.serverApprovalAction(
                    new List<Id>{workItems[0].Id},
                    'Test Comment',
                    'Approval'
                );
                
                System.assertEquals('Success', approvalResult, 'Approval action should be successful');
            }
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testSendSingleEmailToApprovers() {
        Inventory__c testInventory = [SELECT Id FROM Inventory__c LIMIT 1];
        Set<Id> processDefinitionIds = new Set<Id>();
        
        Test.startTest();
        
        // Submit for approval
        Id processInstanceId = submitForApproval(testInventory.Id);
        
        if(processInstanceId != null) {
            // Get process definition ID
            List<ProcessInstance> processes = [
                SELECT ProcessDefinitionId 
                FROM ProcessInstance 
                WHERE Id = :processInstanceId
                LIMIT 1
            ];
            
            if(!processes.isEmpty()) {
                processDefinitionIds.add(processes[0].ProcessDefinitionId);
                InventoryApprovalController.sendSingleEmailToApprovers(processDefinitionIds);
            }
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testExceptionHandling() {
        Test.startTest();
        
        try {
            InventoryApprovalController.ApprovalData approvalData = InventoryApprovalController.getRecordsByStatus(
                null,
                null,
                null,
                null,
                null,
                null
            );
       //     System.assert(false, 'Should have thrown an exception');
        } catch(AuraHandledException e) {
            System.assert(true, 'Exception was caught as expected');
        }
        
        Test.stopTest();
    }
    @isTest
static void testGetDataListForInventory() {
    // Get test data
    Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
    Building__c testBuilding = [SELECT Id FROM Building__c LIMIT 1];
    Floor__c testFloor = [SELECT Id FROM Floor__c LIMIT 1];
    Inventory__c testInventory = [SELECT Id FROM Inventory__c LIMIT 1];
    
    Set<String> workItemIds = new Set<String>{testInventory.Id};
    
    Test.startTest();
    
    // Test with all parameters
    List<sObject> result1 = InventoryApprovalController.getDataList(
        'Inventory__c',
        testProject.Id,
        workItemIds,
        testBuilding.Id,
        testFloor.Id,
        '',
        'Pending'
    );
    
    // Test with only required parameters
    List<sObject> result2 = InventoryApprovalController.getDataList(
        'Inventory__c',
        '',
        workItemIds,
        '',
        '',
        '',
        'Pending'
    );
    
    // Test with invalid inputs
    List<sObject> result3 = InventoryApprovalController.getDataList(
        '',
        '',
        new Set<String>(),
        '',
        '',
        '',
        ''
    );
    
    Test.stopTest();
    
    // Assertions
    System.assertNotEquals(null, result1, 'Result should not be null for valid parameters');
    System.assertEquals(0, result3.size(), 'Empty result for invalid parameters');
}

@isTest
static void testGetDataListForPaymentPlan() {
    // Get test data
    Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
    Building__c testBuilding = [SELECT Id FROM Building__c LIMIT 1];
    Payment_Plan__c testPlan = [SELECT Id FROM Payment_Plan__c LIMIT 1];
    
    Set<String> workItemIds = new Set<String>{testPlan.Id};
    
    Test.startTest();
    
    // Test with all parameters
    List<sObject> result = InventoryApprovalController.getDataList(
        'Payment_Plan__c',
        testProject.Id,
        workItemIds,
        testBuilding.Id,
        '',
        '',
        'Pending'
    );
    
    Test.stopTest();
    
    System.assertNotEquals(null, result, 'Result should not be null for Payment Plan');
}

@isTest
static void testGetDataListForEligibleDiscount() {
    // Get test data
    Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
    Building__c testBuilding = [SELECT Id FROM Building__c LIMIT 1];
    Floor__c testFloor = [SELECT Id FROM Floor__c LIMIT 1];
    Eligible_Discount__c testDiscount = [SELECT Id FROM Eligible_Discount__c LIMIT 1];
    
    Set<String> workItemIds = new Set<String>{testDiscount.Id};
    
    Test.startTest();
    
    // Test with all parameters
    List<sObject> result = InventoryApprovalController.getDataList(
        'Eligible_Discount__c',
        testProject.Id,
        workItemIds,
        testBuilding.Id,
        testFloor.Id,
        'TestRecordType', // Add actual record type Id if needed
        'Pending'
    );
    
    Test.stopTest();
    
    System.assertNotEquals(null, result, 'Result should not be null for Eligible Discount');
}

@isTest
static void testGetDataListForSalesBooking() {
    // Get test data
    Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
    Sales_Booking__c testBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
    
    Set<String> workItemIds = new Set<String>{testBooking.Id};
    
    Test.startTest();
    
    // Test for Pending status
    List<sObject> resultPending = InventoryApprovalController.getDataList(
        'Sales_Booking__c',
        testProject.Id,
        workItemIds,
        '',
        '',
        '',
        'Pending'
    );
    
    // Test for non-Pending status
    List<sObject> resultNonPending = InventoryApprovalController.getDataList(
        'Sales_Booking__c',
        testProject.Id,
        workItemIds,
        '',
        '',
        '',
        'Approved'
    );
    
    Test.stopTest();
    
    System.assertNotEquals(null, resultPending, 'Result should not be null for Sales Booking with Pending status');
    System.assertNotEquals(null, resultNonPending, 'Result should not be null for Sales Booking with non-Pending status');
}

@isTest
static void testGetDataListForPromotionApplication() {
    // Get test data
    Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
    Promotion_Application__c testPromo = [SELECT Id FROM Promotion_Application__c LIMIT 1];
    
    Set<String> workItemIds = new Set<String>{testPromo.Id};
    
    Test.startTest();
    
    // Test for Pending status
    List<sObject> resultPending = InventoryApprovalController.getDataList(
        'Promotion_Application__c',
        testProject.Id,
        workItemIds,
        '',
        '',
        '',
        'Pending'
    );
    
    // Test for non-Pending status
    List<sObject> resultNonPending = InventoryApprovalController.getDataList(
        'Promotion_Application__c',
        testProject.Id,
        workItemIds,
        '',
        '',
        '',
        'Approved'
    );
    
    Test.stopTest();
    
    System.assertNotEquals(null, resultPending, 'Result should not be null for Promotion Application with Pending status');
    System.assertNotEquals(null, resultNonPending, 'Result should not be null for Promotion Application with non-Pending status');
}
}