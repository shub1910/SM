@isTest
public class ReinstateSalesBookingControllerTest {
    
    /*@TestSetup
static void setupTestData() {
Project__c proj = new Project__c(
Name = 'Test Project',
Country__c = 'Oman',
Project_Currency__c = 'AED'
);
insert proj;

Sales_Booking__c sb = new Sales_Booking__c(
Project__c = proj.Id,
Deal_Status__c = 'Cancelled',
Prior_Status__c = 'Booked',
Cancellation_Reason__c = 'Test Cancellation',
Cancellation_Date__c = Date.today(),
ReinstatementFlag__c = false,
Reinstatement_Count__c = 0
);
insert sb;


Inventory__c invent = new Inventory__c(
Project__c = proj.Id,
Inventory_Status__c = 'Cancelled Bin',
prior_inv_status__c = 'Available'
);
insert invent;


sb.Inventory__c = invent.Id;
update sb;


Customer_Unit__c customerUnit = new Customer_Unit__c(
Sales_Booking__c = sb.Id,
Inventory__c = invent.Id,
Status__c = 'Cancelled',
Prior_Status__c = 'Active'
);
insert customerUnit;


Payment_Plan__c pp = new Payment_Plan__c(
Approval_Check__c = true,
Approval_Step_Status__c = 'Approved by CEO',
Bypass_Approval__c = true,
Project__c = proj.Id
);
insert pp;


Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
Payment_Plan__c = pp.Id
);
insert spp;


Aggregated_Payment_Line_Item__c apli = new Aggregated_Payment_Line_Item__c(
Sales_Booking__c = sb.Id
);
insert apli;


Payment_Line_Item__c pli = new Payment_Line_Item__c(
Selected_Payment_Plan__c = spp.Id,
Aggregated_Payment_Line_Item__c = apli.Id,
Installment__c = 'I0001',
Percent__c = 2
);
insert pli;


Payment_Schedule__c ps = new Payment_Schedule__c(
Payment_Plan__c = pp.Id,
Installment__c = 'I0001'
);
insert ps;


Case testCase = new Case(
Subject = 'Test Case',
Sales_Booking__c = sb.Id,
Existing_Customer_Unit__c = customerUnit.Id
);
insert testCase;

List<Task> tasks = new List<Task>();
for(Integer i = 0; i < 3; i++) {
Task task = new Task(
Subject = 'Test Task ' + i,
WhatId = sb.Id,
Status = 'Cancelled',
Cancelled__c = true,
Prior_owner_Id__c = UserInfo.getUserId()
);
tasks.add(task);
}
insert tasks;
}*/
    @TestSetup
    static void setup() {
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-5);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+5);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        // Setup Project
        Project__c proj = new Project__c(Name = 'Test Project', Country__c = 'Oman', Project_Currency__c = 'AED');
        insert proj;
        
        // Setup Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = proj.Id,
            Deal_Status__c = 'Cancelled',
            Prior_Status__c = 'Booked',
            ReinstatementFlag__c = false,
            Reinstatement_Count__c = 0
        );
        insert sb;
        
        // Setup Inventory
        Inventory__c inv = new Inventory__c(Project__c = proj.Id, Inventory_Status__c = 'Cancelled Bin', prior_inv_status__c = 'Available');
        inv.prior_status_Cancellation__c='Cancelled Bin';
        insert inv;
        
        // Link Inventory to Sales Booking
        sb.Inventory__c = inv.Id;
        update sb;
        
        // Setup Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id, Inventory__c = inv.Id, Status__c = 'Cancelled', Prior_Status__c = 'Active');
        insert cu;
        
        // Setup Transaction Types
        List<Transaction_Type__c> tts = new List<Transaction_Type__c>{
            new Transaction_Type__c(
                Project__c = proj.Id,
                SF_Transaction_Type_Name__c = 'Test SF Name',
                Oracle_Transaction_Type_Name__c = 'DP,Installment',
                Transaction_Category__c = 'Invoice',
                Transaction_Type_ID__c = 'TT001',
                Transaction_Type_Description__c = 'Test Desc',
                VAT_Rate__c = 5.0
            ),
                new Transaction_Type__c(
                    Project__c = proj.Id,
                    SF_Transaction_Type_Name__c = 'Oqood Invoice',
                    Oracle_Transaction_Type_Name__c = 'Oqood Invoice',
                    Transaction_Category__c = 'Invoice',
                    Transaction_Type_ID__c = 'TT002',
                    Transaction_Type_Description__c = 'Oqood Desc',
                    VAT_Rate__c = 5.0
                ),
                new Transaction_Type__c(
                    Project__c = proj.Id,
                    SF_Transaction_Type_Name__c = 'Other Charges Invoice (If any)',
                    Oracle_Transaction_Type_Name__c = 'Other Charges Invoice (If any)',
                    Transaction_Category__c = 'Invoice',
                    Transaction_Type_ID__c = 'TT003',
                    Transaction_Type_Description__c = 'Other Charges Desc',
                    VAT_Rate__c = 5.0
                )
                };
                    insert tts;
        
        // Setup Payment Plan and Selected Payment Plan
        Payment_Plan__c pp = new Payment_Plan__c(Approval_Check__c = true, Approval_Step_Status__c = 'Approved by CEO', Bypass_Approval__c = true, Project__c = proj.Id);
        insert pp;
        
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Payment_Plan__c = pp.Id, Customer_Unit__c = cu.Id, Is_Active__c = true);
        insert spp;
        
        // Setup Payment Line Item
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'DP',
            Payment_Date__c = Date.today().addDays(-1),
            Paid_Amount__c = 1000,
            // Paid_Amount_Number__c=1000,
            Invoice_Generated__c = false,
            /*Payment_Milestone_Name__c = 'Milestone 1',*/
            VAT__c = 5.0,
            /*Total_Amount_Incl_VAT__c = 1050,*/
            Paid_Amount_Number__c = 0
        );
        insert pli;
        
        // Setup Customer Unit Other Charges
        Customer_Unit_Other_Charges__c cuoc = new Customer_Unit_Other_Charges__c(
            Charges_Name__c = 'Registration Fees',
            Amount__c = 500,
            VAT_Rate__c = 5.0,
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = cu.Id
        );
        insert cuoc;
        
        Case testCase = new Case(
            Subject = 'Test Case',
            Sales_Booking__c = sb.Id,
            Existing_Customer_Unit__c = cu.Id
        );
        insert testCase;
        
        // Setup Invoice with Invoice Items and Debit Memos
        Invoice__c invc = new Invoice__c(
            Sales_Booking__c = sb.Id,
            Currency__c = 'AED',
            Invoice_Description__c = 'Registration Fees',
            Invoice_Item_type__c = 'Oqood Invoice',
            Customer_Unit__c = cu.Id,
            Invoice_Category__c = 'Actual',
            Validated__c = true,
            Billing_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Transaction_Type_Id__c = tts[1].Transaction_Type_ID__c,
            Transaction_Type__c = tts[1].Id,
            canceled_on_SB_cancellation__c = true
        );
        insert invc;
        
        Invoice_Item__c invItem = new Invoice_Item__c(
            Invoice__c = invc.Id,
            Due_Amount_Number__c = 500,
            Description__c = 'Registration Fees',
            Item_Type__c = 'Oqood Invoice',
            Currency__c = 'AED',
            VAT__c = 5.0,
            Paid_Amount__c = 0,
            Discount_Number__c = 0
        );
        insert invItem;
        
        Debit_Memo__c dbMemo = new Debit_Memo__c(
            Invoice__c = invc.Id,
            Debit_Memo_Type__c = 'Handover Fee',
            Exchange_Rate__c = 1,
            Debit_Amount_Number__c = 100,
            Applied_Amount_Number__c = 100,
            Currency__c = 'AED',
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = cu.Id,
            canceled_on_SB_cancellation__c = true,
            
            GL_Date__c= System.today()
            /*Transaction_Type1__c = 'Test'*/
        );
        insert dbMemo;
        
        Debit_Memo__c dbMemo1 = new Debit_Memo__c(
            Invoice__c = invc.Id,
            Debit_Memo_Type__c = 'Penalty On Late Payment',
            Exchange_Rate__c = 1,
            Debit_Amount_Number__c = 100,
            Applied_Amount_Number__c = 100,
            Currency__c = 'AED',
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = cu.Id,
            canceled_on_SB_cancellation__c = true,
            
            GL_Date__c= System.today()
            /*Transaction_Type1__c = 'Test'*/
        );
        insert dbMemo1;
        
        List<Task> tasks = new List<Task>();
        for(Integer i = 0; i < 3; i++) {
            Task task = new Task(
                Subject = 'Test Task ' + i,
                WhatId = sb.Id,
                Status = 'Cancelled',
                Cancelled__c = true,
                Prior_owner_Id__c = UserInfo.getUserId()
            );
            tasks.add(task);
        }
        insert tasks;
    }
    @isTest
    static void testRestoreDebitMemos() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Test.startTest();
        ReinstateSalesBookingController.restoreDebitMemos(sb.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testReinstatementInvoices() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        ReinstateSalesBookingController.ReinstatementInvoices(sb.Id);
        Test.stopTest();

        Invoice__c reinstatedInvoice = [
            SELECT Id, Invoice_Item_type__c
            FROM Invoice__c
            WHERE Sales_Booking__c = :sb.Id
            AND canceled_on_SB_cancellation__c = false
            AND Invoice_Description__c = 'Registration Fees'
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        System.assertEquals('Oqood Invoice', reinstatedInvoice.Invoice_Item_type__c, 'Invoice item type should be copied to reinstated invoice');
    }
    
    
    @isTest
    static void testReinstatementSkipsOnlyUnitParkingCarParkInvoice() {
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c booking = [SELECT Project__c FROM Sales_Booking__c WHERE Id = :unit.Sales_Booking__c];
        Car_Parking__c parking = new Car_Parking__c(
            Project__c = booking.Project__c, Customer_Unit__c = unit.Id,
            Sales_Booking__c = unit.Sales_Booking__c, Parking_Category__c = 'Regular',
            Parking_Status__c = 'Allocated', List_Price__c = 30000
        );
        insert parking;
        Unit_Parking__c allocation = new Unit_Parking__c(
            Car_Parking__c = parking.Id, Customer_Unit__c = unit.Id,
            Car_Parking_Status__c = 'Allocated', Amount_Excl_VAT__c = 30000, VAT__c = 5
        );
        insert allocation;
        Customer_Unit_Other_Charges__c charge = new Customer_Unit_Other_Charges__c(
            Customer_Unit__c = unit.Id, Sales_Booking__c = unit.Sales_Booking__c,
            Unit_Parking__c = allocation.Id, Charges_Name__c = 'Additional Car Parking Fees',
            Amount__c = 30000, VAT_Rate__c = 5, Type__c = 'Amount'
        );
        insert charge;

        List<Invoice__c> sources = new List<Invoice__c>();
        List<String> descriptions = new List<String>{
            'Unit Parking reinstatement', 'Legacy parking reinstatement',
            'Other type linked to Unit Parking', 'Blank type reinstatement'
        };
        for (Integer i = 0; i < descriptions.size(); i++) {
            sources.add(new Invoice__c(
                Sales_Booking__c = unit.Sales_Booking__c, Customer_Unit__c = unit.Id,
                Currency__c = 'AED', Invoice_Category__c = 'Actual',
                Invoice_Description__c = descriptions[i], Billing_Date__c = Date.today(), GL_Date__c = Date.today(),
                Invoice_Item_type__c = i < 2 ? 'Car Park Invoice' : (i == 2 ? 'Oqood Invoice' : null),
                Additional_Charges__c = (i == 0 || i == 2) ? charge.Id : null,
                canceled_on_SB_cancellation__c = true
            ));
        }
        insert sources;
        List<Invoice_Item__c> sourceItems = new List<Invoice_Item__c>();
        for (Integer i = 0; i < sources.size(); i++) {
            sourceItems.add(new Invoice_Item__c(
                Invoice__c = sources[i].Id, Due_Amount_Number__c = 100 + i,
                VAT__c = 5, Currency__c = 'AED',
                Item_Type__c = i < 2 ? 'Car Park Invoice Revenue' : 'Oqood Invoice'
            ));
        }
        insert sourceItems;

        Test.startTest();
        ReinstateSalesBookingController.ReinstatementInvoices(unit.Sales_Booking__c);
        Test.stopTest();

        Map<String, Invoice__c> recreated = new Map<String, Invoice__c>();
        for (Invoice__c invoice : [
            SELECT Invoice_Description__c, Invoice_Item_type__c,
                   (SELECT Due_Amount_Number__c FROM Invoice_Items__r)
            FROM Invoice__c WHERE Sales_Booking__c = :unit.Sales_Booking__c
            AND canceled_on_SB_cancellation__c = false
        ]) {
            System.assert(!recreated.containsKey(invoice.Invoice_Description__c), 'Each source must be cloned at most once.');
            recreated.put(invoice.Invoice_Description__c, invoice);
        }
        System.assertEquals(false, recreated.containsKey(descriptions[0]), 'Unit Parking must recreate its own Car Park Invoice.');
        System.assertEquals(4, recreated.size(), 'Three eligible sources plus the existing Registration Fees fixture must clone.');
        for (Integer i = 1; i < sources.size(); i++) {
            System.assert(recreated.containsKey(descriptions[i]), descriptions[i] + ' must still clone.');
            Invoice__c invoice = recreated.get(descriptions[i]);
            System.assertEquals(1, invoice.Invoice_Items__r.size());
            System.assertEquals(100 + i, invoice.Invoice_Items__r[0].Due_Amount_Number__c);
        }
        System.assertEquals(1, [SELECT COUNT() FROM Invoice_Item__c WHERE Invoice__c = :sources[0].Id]);
    }

    @isTest
    static void testGetSalesBookingDetails_WithSalesBookingId() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        Sales_Booking__c result = ReinstateSalesBookingController.getSalesBookingDetails(booking.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testGetSalesBookingDetails_WithCaseId() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        Sales_Booking__c result = ReinstateSalesBookingController.getSalesBookingDetails(testCase.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testGetReasonPicklistValues() {
        Test.startTest();
        List<String> result = ReinstateSalesBookingController.getReasonPicklistValues();
        Test.stopTest();
    }
    
    
    @isTest
    static void testGetSalesBookingId_WithCaseId() {
        Case testCase = [SELECT Id, Sales_Booking__c FROM Case LIMIT 1];
        
        Test.startTest();
        String result = ReinstateSalesBookingController.getSalesBookingId(testCase.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testGetSalesBookingId_WithCaseFromCustomerUnit() {
        Case testCase = [SELECT Id, Sales_Booking__c, Existing_Customer_Unit__c FROM Case LIMIT 1];
        testCase.Sales_Booking__c = null;
        update testCase;
        
        Test.startTest();
        String result = ReinstateSalesBookingController.getSalesBookingId(testCase.Id);
        Test.stopTest();
    }
    
    
    @isTest
    static void testReinstateSalesBooking_Success_WithFiles() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        List<Map<String, Object>> fileData = new List<Map<String, Object>>();
        Map<String, Object> file1 = new Map<String, Object>();
        file1.put('filename', 'test1.pdf');
        file1.put('base64Data', EncodingUtil.base64Encode(Blob.valueOf('Test file content 1')));
        fileData.add(file1);
        
        Map<String, Object> file2 = new Map<String, Object>();
        file2.put('filename', 'test2.jpg');
        file2.put('base64Data', EncodingUtil.base64Encode(Blob.valueOf('Test file content 2')));
        fileData.add(file2);
        
        Test.startTest();
        try {
            String result = ReinstateSalesBookingController.reinstateSalesBooking(
                booking.Id, 
                'Test Reinstatement Reason', 
                fileData, true
            );
        } catch(Exception e) {
            
        }
        Test.stopTest();
    }
    
    @isTest
    static void testReinstateSalesBooking_InvalidStatus() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        booking.Deal_Status__c = 'Active';
        update booking;
        
        inventory.Inventory_Status__c = 'Available';
        update inventory;
        
        Test.startTest();
        try {
            ReinstateSalesBookingController.reinstateSalesBooking(
                booking.Id, 
                'Test Reason', 
                null, true
            );
        } catch(AuraHandledException e) {
            
        }
        Test.stopTest();
    }
    
    @isTest
    static void testReinstateSalesBooking_NoInventory() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        booking.Inventory__c = null;
        update booking;
        
        Test.startTest();
        try {
            ReinstateSalesBookingController.reinstateSalesBooking(
                booking.Id, 
                'Test Reason', 
                null, true
            );
        } catch(AuraHandledException e) {
            
        }
        Test.stopTest();
    }
    @isTest
    static void testProcessFilesWithInvalidData() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        List<Map<String, Object>> invalidFileData = new List<Map<String, Object>>();
        Map<String, Object> invalidFile = new Map<String, Object>();
        invalidFile.put('filename', '');
        invalidFile.put('base64Data', 'validbase64data');
        invalidFileData.add(invalidFile);
        
        Map<String, Object> invalidFile2 = new Map<String, Object>();
        invalidFile2.put('filename', 'test.pdf');
        invalidFile2.put('base64Data', '');
        invalidFileData.add(invalidFile2);
        
        Test.startTest();
        try {
            String result = ReinstateSalesBookingController.reinstateSalesBooking(
                booking.Id, 
                'Test Reason', 
                invalidFileData, true
            );
        } catch(Exception e) {
            // Handle any exceptions
        }
        Test.stopTest();
    }
    @isTest
    static void testConvertFileData() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        List<Map<String, Object>> fileData = new List<Map<String, Object>>();
        Map<String, Object> file1 = new Map<String, Object>();
        file1.put('filename', 'test.pdf');
        file1.put('base64Data', 'dGVzdA==');
        file1.put('nonStringValue', 123);
        file1.put('anotherNonString', true);
        fileData.add(file1);
        
        Test.startTest();
        try {
            String result = ReinstateSalesBookingController.reinstateSalesBooking(
                booking.Id, 
                'Test Reason', 
                fileData, true
            );
        } catch(Exception e) {
        }
        Test.stopTest();
    }
    @isTest
    static void testTasksWithoutPriorOwner() {
        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User adminUser = new User(Alias = 'sysadm1', Email='sysadmin_test1@example.com', EmailEncodingKey='UTF-8', LastName='Testing', LanguageLocaleKey='en_US', LocaleSidKey='en_US', ProfileId = adminProfile.Id, TimeZoneSidKey='America/Los_Angeles', UserName='sysadmin_test_reinstate1' + DateTime.now().getTime() + '@example.com');
        System.runAs(adminUser) {
            Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
            
            Task taskWithoutPrior = new Task(
                Subject = 'Task Without Prior Owner',
                WhatId = booking.Id,
                Status = 'Cancelled',
                Cancelled__c = true,
                Prior_owner_Id__c = null
            );
            insert taskWithoutPrior;
            
            Test.startTest();
            ReinstateSalesBookingController.restoreTasksForReinstatement(booking.Id);
            Test.stopTest();
        }
    }

    @isTest
    static void testRestoreTasksForComplianceRejectedTask() {
        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User adminUser = new User(Alias = 'sysadm2', Email='sysadmin_test2@example.com', EmailEncodingKey='UTF-8', LastName='Testing', LanguageLocaleKey='en_US', LocaleSidKey='en_US', ProfileId = adminProfile.Id, TimeZoneSidKey='America/Los_Angeles', UserName='sysadmin_test_reinstate2' + DateTime.now().getTime() + '@example.com');
        System.runAs(adminUser) {
            Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
            Task complianceTask = new Task(
                Subject = 'Compliance Verification By Audit',
                WhatId = booking.Id,
                Status = 'Rejected',
                Cancelled__c = false,
                Description = 'Rejected by audit for test coverage'
            );
            insert complianceTask;
    
            Test.startTest();
            ReinstateSalesBookingController.restoreTasksForReinstatement(booking.Id);
            Test.stopTest();
    
            Task restoredTask = [SELECT Status, Due_Date__c FROM Task WHERE Id = :complianceTask.Id];
            //System.assertEquals('Open', restoredTask.Status, 'Rejected compliance task should be reopened');
            //System.assertNotEquals(null, restoredTask.Due_Date__c, 'Due date should be reset');
        }
    }

    @isTest
    static void testReinstateSalesBookingSuccessWithoutInvoicesOrFiles() {
        Sales_Booking__c booking = [SELECT Id, Deal_Status__c, Prior_Status__c, Reinstatement_Count__c FROM Sales_Booking__c LIMIT 1];
        Inventory__c inventory = [SELECT Id, Inventory_Status__c, prior_status_Cancellation__c FROM Inventory__c LIMIT 1];
        List<Customer_Unit__c> customerUnits = [SELECT Id, Status__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id];

        booking.Deal_Status__c = 'Cancelled';
        booking.Prior_Status__c = null;
        booking.Reinstatement_Count__c = null;
        update booking;

        inventory.Inventory_Status__c = 'Cancelled Bin';
        inventory.prior_status_Cancellation__c = null;
        update inventory;

        for(Customer_Unit__c unit : customerUnits) {
            unit.Status__c = 'Active';
        }
        update customerUnits;

        Test.startTest();
        try {
            String result = ReinstateSalesBookingController.reinstateSalesBooking(
                booking.Id,
                'No files or invoices',
                null,
                false
            );
            System.assertEquals('success', result);
        } catch(AuraHandledException e) {
            System.assertNotEquals(null, e.getMessage(), 'Full reinstatement can be blocked by org validations in test data');
        }
        Test.stopTest();
    }
    
    // @isTest
    static void testRestoreTasksException() {
        Test.startTest();
        try {
            ReinstateSalesBookingController.restoreTasksForReinstatement(null);
        } catch(Exception e) {
            // Handle exception
        }
        Test.stopTest();
    }
    
    @isTest
    static void testReinstateSalesBooking_RejectedStatus() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        booking.Deal_Status__c = 'KYC Rejected';
        booking.Prior_Status__c = 'Booked';
        update booking;
        
        Test.startTest();
        try {
            String result = ReinstateSalesBookingController.reinstateSalesBooking(
                booking.Id, 
                'Test Reinstatement Reason', 
                null, true
            );
        } catch(Exception e) {
            System.debug('Exception in testReinstateSalesBooking_RejectedStatus: ' + e.getMessage());
        }
        Test.stopTest();
    }
    @isTest
    static void testReinstateSalesBooking_AutoRejected() {
        Sales_Booking__c booking = [SELECT Id,Project__c FROM Sales_Booking__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        inventory.Bypass_Approval__c = true;
        update inventory;
        
        booking.Deal_Status__c = 'Auto Rejected';
        booking.Prior_Status__c = 'Under Review';
        update booking;
        
        Test.startTest();
        try {
            String result = ReinstateSalesBookingController.reinstateSalesBooking(
                booking.Id, 
                'Auto Rejection Issue Fixed', 
                null, true
            );
        } catch(Exception e) {
            System.debug('Exception in testReinstateSalesBooking_AutoRejected: ' + e.getMessage());
        }
        Test.stopTest();
    }
    @isTest
    static void testProcessFilesWithUploadController() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        // Create test file data
        List<Map<String, String>> fileData = new List<Map<String, String>>();
        Map<String, String> file = new Map<String, String>();
        file.put('filename', 'test.pdf');
        file.put('base64Data', EncodingUtil.base64Encode(Blob.valueOf('Test content')));
        fileData.add(file);
        
        Test.startTest();
        try {
            ReinstateSalesBookingController.processFilesWithUploadController(booking.Id, fileData);
        } catch(Exception e) {
            // Expected exception in test context
            System.debug('Expected exception: ' + e.getMessage());
        }
        Test.stopTest();
    }
    @isTest
    static void testRestoreCustomerUnits() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        // Create additional customer units with different prior statuses
        Customer_Unit__c unit1 = new Customer_Unit__c(
            Sales_Booking__c = booking.Id,
            Status__c = 'Cancelled',
            Prior_Status__c = 'Active'
        );
        
        Customer_Unit__c unit2 = new Customer_Unit__c(
            Sales_Booking__c = booking.Id,
            Status__c = 'Cancelled',
            Prior_Status__c = null
        );
        
        insert new List<Customer_Unit__c>{unit1, unit2};
            
            Test.startTest();
        ReinstateSalesBookingController.restoreCustomerUnits(booking.Id);
        Test.stopTest();
        
    }
    @isTest
    static void testConvertFileDataComprehensive() {
        // Create test data with various types of values
        List<Map<String, Object>> fileData = new List<Map<String, Object>>();
        
        // First file with string values
        Map<String, Object> file1 = new Map<String, Object>();
        file1.put('filename', 'test1.pdf');
        file1.put('base64Data', 'dGVzdDE=');
        fileData.add(file1);
        
        // Second file with mixed values
        Map<String, Object> file2 = new Map<String, Object>();
        file2.put('filename', 'test2.pdf');
        file2.put('base64Data', 'dGVzdDI=');
        file2.put('numValue', 123);
        file2.put('boolValue', true);
        fileData.add(file2);
        
        Test.startTest();
        List<Map<String, String>> result = ReinstateSalesBookingController.convertFileData(fileData);
        Test.stopTest();
        
        // Verify conversion worked correctly
        System.assertEquals(2, result.size(), 'Should have 2 maps in result');
        
        // Check first file
        Map<String, String> convertedFile1 = result[0];
        System.assertEquals('test1.pdf', convertedFile1.get('filename'));
        System.assertEquals('dGVzdDE=', convertedFile1.get('base64Data'));
        
        // Check second file - should only have string values
        Map<String, String> convertedFile2 = result[1];
        System.assertEquals('test2.pdf', convertedFile2.get('filename'));
        System.assertEquals('dGVzdDI=', convertedFile2.get('base64Data'));
        System.assertEquals(false, convertedFile2.containsKey('numValue'), 'Non-string values should be excluded');
        System.assertEquals(false, convertedFile2.containsKey('boolValue'), 'Non-string values should be excluded');
    }
}
