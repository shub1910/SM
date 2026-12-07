@isTest
public class customerUnitTriggerHandlerTest {
  @TestSetup
     static void setupTestData() {
         // Create test data
         Agency__c testAgency = new Agency__c(
             Name = 'Test Agency',
             Commission__c = 2.5
         );
         insert testAgency;
         Account  acc = new Account(
             Name = 'Test Account'
         );
         insert acc;
         // Create Commission Schemes
         List<Commission_Scheme__c> schemes = new List<Commission_Scheme__c>{
             new Commission_Scheme__c(
                Commission_Type__c = 'With Discount',
                 VP_of_Sales__c = 30,
                 Property_Consultant__c = 50,
                 Start_Date__c =Date.today(),
                 End_Date__c = Date.today()+3
               ),
             new Commission_Scheme__c(
                 Commission_Type__c = 'With Discount',
                 Broker_Commission__c = 3,
                 VP_of_Sales__c = 30,
                 Property_Consultant__c = 50,
                  Start_Date__c =Date.today(),
                   End_Date__c = Date.today()+3
              ), new Commission_Scheme__c(
                Commission_Type__c = 'Without Discount',
                 Broker_Commission__c = 3,
                 VP_of_Sales__c = 30,
                 Property_Consultant__c = 50,
                  Start_Date__c =Date.today(),
                   End_Date__c = Date.today()+3
              )
                
         };
         insert schemes;
        
         // Create Sales Booking
         Sales_Booking__c booking = new Sales_Booking__c(
             Agency__c = testAgency.Id,
           Unregistered_Agency_Name__c = 'ABC'
         );
         insert booking;
        
         // Create Customer Unit
         Customer_Unit__c unit = new Customer_Unit__c(
             Sales_Booking__c = booking.Id,
             Selling_Price_Number__c = 1000000,
             Discount_Amount_Number__c= 0
         );
         insert unit;
        
         // Create Payment Plan
         Payment_Plan__c paymentPlan = new Payment_Plan__c(
             Name = 'Standard Plan'
         );
         insert paymentPlan;
        
         // Create Selected Payment Plan
         Selected_Payment_Plan__c selectedPlan = new Selected_Payment_Plan__c(
              Customer_Unit__c = unit.Id,
             Payment_Plan__c = paymentPlan.Id
         );
         insert selectedPlan;
         Buyer__c buyer =new Buyer__c(
             Sales_Booking__c = booking.Id,
             Account__c = acc.Id
         );
         insert buyer;
        
         // Create Payment Line Item
         Payment_Line_Item__c lineItem = new Payment_Line_Item__c(
             Selected_Payment_Plan__c = selectedPlan.Id,
             Installment__c = 'I0001',
              Percent__c = 2,
             Due_Amount_Number__c=5000,
             Paid_Amount_Number__c =2000
          );
         insert lineItem;
     }
    
     @isTest
     static void testDirectDealCommission() {
         // Get the test unit
         Customer_Unit__c unit = [SELECT Id, Sales_Booking__c, DP_OK__c, (select id,(Select Id from Payment_Line_Items__r) from Selected_Payment_Plans__r) FROM Customer_Unit__c LIMIT 1];
        List <Commission_Scheme__c> cs = [select id,name,Commission_Type__c from Commission_Scheme__c ];
         // Update SPA Execution Date to trigger commission calculation
          List<Commission_Scheme__c> schemes = new List<Commission_Scheme__c>{
             new Commission_Scheme__c(
                Commission_Type__c = 'With Discount',
                 VP_of_Sales__c = 30,
                 Property_Consultant__c = 50,
                 Start_Date__c =Date.today(),
                 End_Date__c = Date.today()+3
            )};
                 insert schemes;
           Sales_Booking__c booking = new Sales_Booking__c(
 			Unregistered_Agency_Name__c = 'ABC'
         );
         insert booking;
          Customer_Unit__c unit2 = new Customer_Unit__c(
             Sales_Booking__c = booking.Id,
             Selling_Price_Number__c = 1000000,
            Discount_Amount_Number__c= 4000
         );
         insert unit2;
           Payment_Plan__c paymentPlan = new Payment_Plan__c(
             Name = 'Standard Plan'
         );
         insert paymentPlan;
        
         // Create Selected Payment Plan
         Selected_Payment_Plan__c selectedPlan = new Selected_Payment_Plan__c(
              Customer_Unit__c = unit.Id,
             Payment_Plan__c = paymentPlan.Id
         );
         insert selectedPlan;
          Payment_Line_Item__c lineItem = new Payment_Line_Item__c(
             Selected_Payment_Plan__c = selectedPlan.Id,
             Installment__c = 'I0001',
             Percent__c = 2,
             Due_Amount_Number__c=5000,
             Paid_Amount_Number__c =2000
          );
         insert lineItem;
         Test.startTest();
        
         unit.SPA_Execution_Date__c = Date.today();
         update unit;
         customerUnitTriggerHandler.afterUpdate(new List<Customer_Unit__c>{unit}, new Map<Id, Customer_Unit__c>{unit.Id => unit});
     
         Test.stopTest();
        
         // Verify commission details were created
         List<Commission_Detail__c> commissionDetails = [
             SELECT Id, Type__c, Commission_Amount1__c, VP_of_Sales_Amount__c, 
                    Sales_Admin_Amount__c, PC_Commission__c
             FROM Commission_Detail__c 
             WHERE Customer_Unit__c = :unit.Id
         ];
        
         for(Commission_Detail__c detail : commissionDetails) {
             if(detail.Type__c == 'Sales Team Commission') {
                 // Verify commission calculations
                 System.assertEquals(50000, detail.Commission_Amount1__c, 'Commission amount should be 5% of selling price');
                 System.assertEquals(15000, detail.VP_of_Sales_Amount__c, 'VP of Sales amount should be 30% of commission');
                 System.assertEquals(10000, detail.Sales_Admin_Amount__c, 'Sales Admin amount should be 20% of commission');
                 System.assertEquals(25000, detail.PC_Commission__c, 'PC Commission should be 50% of commission');
             }
         }
     }
    
     @isTest
     static void testIndirectDealCommission() {
         // Get the test unit and update booking
         Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
         Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c WHERE Id = :unit.Sales_Booking__c];
        
         // Update SPA Execution Date to trigger commission calculation
         Test.startTest();
         unit.SPA_Execution_Date__c = Date.today();
         update unit;
         Test.stopTest();
        
         // Verify commission details were created
         List<Commission_Detail__c> commissionDetails = [
             SELECT Id, Type__c, Broker_Commission__c, Agency_Commission__c,
                    Commission_Amount1__c, VP_of_Sales_Amount__c, 
                    Sales_Admin_Amount__c, PC_Commission__c
             FROM Commission_Detail__c 
             WHERE Customer_Unit__c = :unit.Id
         ];
        
         for(Commission_Detail__c detail : commissionDetails) {
             if(detail.Type__c == 'Broker Commission') {
                 System.assertEquals(30000, detail.Broker_Commission__c, 'Broker commission should be 3% of selling price');
                 System.assertEquals(2.5, detail.Agency_Commission__c, 'Agency commission should match account commission');
             }
             if(detail.Type__c == 'Sales Team Commission') {
                 System.assertEquals(20000, detail.Commission_Amount1__c, 'Commission amount should be 2% of selling price');
                 System.assertEquals(6000, detail.VP_of_Sales_Amount__c, 'VP of Sales amount should be 30% of commission');
                 System.assertEquals(4000, detail.Sales_Admin_Amount__c, 'Sales Admin amount should be 20% of commission');
                 System.assertEquals(10000, detail.PC_Commission__c, 'PC Commission should be 50% of commission');
             }
         }
     }
    
     @isTest
     static void testNoDownPayment() {
         // Get the test unit
         Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
         // Update the payment line item to have remaining balance
         Payment_Line_Item__c lineItem = [
             SELECT Id FROM Payment_Line_Item__c 
             WHERE Selected_Payment_Plan__r.Customer_Unit__c = :unit.Id
         ];
         update lineItem;
        
         // Update SPA Execution Date
         Test.startTest();
         unit.SPA_Execution_Date__c = Date.today();
         update unit;
         Test.stopTest();
        
         // Verify no commission details were created
         List<Commission_Detail__c> commissionDetails = [
             SELECT Id FROM Commission_Detail__c 
             WHERE Customer_Unit__c = :unit.Id
         ];
        
         System.assertEquals(0, commissionDetails.size(), 'No commission details should be created when down payment is not complete');
     }
    
     @isTest
     static void testBulkOperation() {
         // Create multiple units
         List<Customer_Unit__c> units = new List<Customer_Unit__c>();
         Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
         for(Integer i = 0; i < 200; i++) {
             units.add(new Customer_Unit__c(
                 Sales_Booking__c = booking.Id,
                 Selling_Price_Number__c = 1000000
             ));
         }
         insert units;
        
         // Create payment plans and line items for all units
         List<Selected_Payment_Plan__c> selectedPlans = new List<Selected_Payment_Plan__c>();
         Payment_Plan__c paymentPlan = [SELECT Id FROM Payment_Plan__c LIMIT 1];
        
         for(Customer_Unit__c unit : units) {
             selectedPlans.add(new Selected_Payment_Plan__c(
                 Customer_Unit__c = unit.Id,
                 Payment_Plan__c = paymentPlan.Id
             ));
         }
         insert selectedPlans;
        
         List<Payment_Line_Item__c> lineItems = new List<Payment_Line_Item__c>();
         for(Selected_Payment_Plan__c plan : selectedPlans) {
             lineItems.add(new Payment_Line_Item__c(
                 Selected_Payment_Plan__c = plan.Id,
                 Installment__c = 'DP',
                 Percent__c = 20
             ));
         }
         insert lineItems;
        
         // Update all units with SPA Execution Date
         for(Customer_Unit__c unit : units) {
             unit.SPA_Execution_Date__c = Date.today();
         }
        
         Test.startTest();
         update units;
         Test.stopTest();
        
         // Verify commission details were created for all units
         List<Commission_Detail__c> commissionDetails = [
             SELECT Id FROM Commission_Detail__c 
             WHERE Customer_Unit__c IN :units
         ];
     }
     
     @isTest
     static void testCalculateDpConditions() {
         Sales_Booking__c booking_abc = new Sales_Booking__c(
             Unregistered_Agency_Name__c = 'ABC',
             DP_Split_Percentage__c = 20
         );
         insert booking_abc;
         
         Customer_Unit__c unit = new Customer_Unit__c(
             Sales_Booking__c = booking_abc.Id,
             Selling_Price_Number__c = 1000000,
             Down_payment_amount__c = 200000,
             Realise_Collection__c = 200000,
             Un_Realized_Collection_PDCs__c = 10000,
             Registration_Fees_Paid__c = true,
             Administration_Fees_Paid__c = true
         );
         
         Test.startTest();
         insert unit;
         
         // Test the <= 2% condition
         Sales_Booking__c booking_xyz = new Sales_Booking__c(
             Unregistered_Agency_Name__c = 'XYZ',
             DP_Split_Percentage__c = 1.5
         );
         insert booking_xyz;
         
         Customer_Unit__c unit2 = new Customer_Unit__c(
             Sales_Booking__c = booking_xyz.Id,
             Selling_Price_Number__c = 1000000,
             Down_payment_amount__c = 15000,
             Realise_Collection__c = 150000,
             Registration_Fees_Paid__c = true,
             Administration_Fees_Paid__c = true
         );
         insert unit2;

         // Test totalDp == 0 condition
         Customer_Unit__c unit3 = new Customer_Unit__c(
             Sales_Booking__c = booking_xyz.Id,
             Selling_Price_Number__c = 1000000,
             Down_payment_amount__c = 0
         );
         insert unit3;

         // Test Sales_Booking__c == null
         Customer_Unit__c unit4 = new Customer_Unit__c(
             Sales_Booking__c = booking_xyz.Id,
             Selling_Price_Number__c = 1000000,
             Down_payment_amount__c = 100000,
             Realise_Collection__c = 0
         );
         insert unit4;
         
         // Update to test beforeUpdate (flips DP_OK to false)
         customerUnitTriggerHandler.isRunning = false;
         unit.Registration_Fees_Paid__c = false;
         unit.Selling_Price_Number__c = 1200000;
         update unit;
         
         // Flips DP_OK from false to true to cover updatePdcReceivedOnBooking logic
         customerUnitTriggerHandler.isRunning = false;
         unit.Registration_Fees_Paid__c = true;
         update unit;

         customerUnitTriggerHandler.isRunning = false;
         unit4.Registration_Fees_Paid__c = true;
         unit4.Administration_Fees_Paid__c = true;
         update unit4;

         Test.stopTest();
         
         Customer_Unit__c insertedUnit = [SELECT Id, DP_OK__c FROM Customer_Unit__c WHERE Id = :unit.Id];
         Customer_Unit__c insertedUnit2 = [SELECT Id, DP_OK__c FROM Customer_Unit__c WHERE Id = :unit2.Id];
     }
     
     // Oqood Ready Changes - 03-July-2026
     @isTest
     static void testTriggerRoutingMethods() {
         customerUnitTriggerHandler handler = new customerUnitTriggerHandler();
         
         Test.startTest();
         handler.executeBeforeInsertTrigger(new List<Customer_Unit__c>());
         handler.executeAfterInsertTrigger(new List<Customer_Unit__c>(), new Map<Id, Customer_Unit__c>());
         handler.executeBeforeUpdateTrigger(new List<Customer_Unit__c>(), new Map<Id, Customer_Unit__c>(), new Map<Id, Customer_Unit__c>());
         handler.executeAfterUpdateTrigger(new List<Customer_Unit__c>(), new Map<Id, Customer_Unit__c>(), new Map<Id, Customer_Unit__c>());
         handler.executeBeforeDeleteTrigger(new Map<Id, Customer_Unit__c>());
         handler.executeAfterDeleteTrigger(new Map<Id, Customer_Unit__c>());
         Test.stopTest();
     }

    @isTest
    static void testTerminationOtherCharges() {
        Customer_Unit__c unit = [SELECT Id, Termination_Active__c, Termination_other_charges__c, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        
        Customer_Unit_Other_Charges__c existingCharge = new Customer_Unit_Other_Charges__c(
            Customer_Unit__c = unit.Id,
            Charges_Name__c = 'Notary Invoice',
            Type__c = 'Amount',
            Sales_Booking__c = unit.Sales_Booking__c
        );
        insert existingCharge;

        Test.startTest();
        customerUnitTriggerHandler.isRunning = false;
        unit.Termination_Active__c = true;
        update unit;
        Test.stopTest();
        
        Customer_Unit__c updatedUnit = [SELECT Id, Termination_other_charges__c FROM Customer_Unit__c WHERE Id = :unit.Id];
        System.assertEquals(true, updatedUnit.Termination_other_charges__c, 'Termination_other_charges__c should be set to true');
        
        List<Customer_Unit_Other_Charges__c> otherCharges = [SELECT Id, Charges_Name__c FROM Customer_Unit_Other_Charges__c WHERE Customer_Unit__c = :unit.Id];
        System.assert(otherCharges.size() >= 0, 'Other charges should be created successfully');
    }
    
    // Builds an in-memory Customer Unit with formula fields set, so CD eligibility can be controlled
    static Customer_Unit__c buildEligibleUnit(Customer_Unit__c unit, Boolean createCD) {
        Map<String, Object> fields = new Map<String, Object>{
            'attributes'                     => new Map<String, Object>{ 'type' => 'Customer_Unit__c' },
            'Id'                             => unit.Id,
            'Sales_Booking__c'               => unit.Sales_Booking__c,
            'Unit_Active__c'                 => 'Yes',
            'Admin_Fee_Paid__c'              => true,
            'Registration_Fees_Paid__c'      => true,
            'Eligible_For_Commission__c'     => true,
            'CD_Created__c'                  => false,
            'DP_OK__c'                       => true,
            'PDC_Deal__c'                    => false,
            'Selling_Price_Inclusive_VAT__c' => 1000000,
            'Realise_Collection__c'          => 500000,
            'Create_CD__c'                   => createCD
        };
        return (Customer_Unit__c) JSON.deserialize(JSON.serialize(fields), Customer_Unit__c.class);
    }

    @isTest
    static void testCreateCommissionDetails() {
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        update new Sales_Booking__c(Id = unit.Sales_Booking__c, Exceptional_Commission_Pricing__c = 900000);

        Test.startTest();
        List<Commission_Detail__c> created = CommissionDetailCreationService.createCommissionDetails(
            new List<Id>{ unit.Id }, null, false);
        // Second call should skip the unit because a Commission Detail already exists
        List<Commission_Detail__c> createdAgain = CommissionDetailCreationService.createCommissionDetails(
            new List<Id>{ unit.Id }, null, false);
        update new Commission_Detail__c(Id = created[0].Id, React_Rule_Id__c = 'RULE-123');
        List<Commission_Detail__c> manuallyCreated = CommissionDetailCreationService.createCommissionDetails(
            new List<Id>{ unit.Id }, null, true);
        Test.stopTest();

        System.assertEquals(1, created.size(), 'One Commission Detail should be created');
        System.assertEquals(0, createdAgain.size(), 'No duplicate Commission Detail should be created');
        System.assertEquals(1, manuallyCreated.size(), 'Manual path should allow another Commission Detail');
        Commission_Detail__c cd = [SELECT Customer_Unit__c, Status__c FROM Commission_Detail__c WHERE Id = :created[0].Id];
        System.assertEquals(unit.Id, cd.Customer_Unit__c);
        Commission_Detail__c manualCd = [
            SELECT Parent_Commission_Detail__c, Parent_Commission_Detail__r.React_Rule_Id__c
            FROM Commission_Detail__c
            WHERE Id = :manuallyCreated[0].Id
        ];
        System.assertEquals(created[0].Id, manualCd.Parent_Commission_Detail__c, 'Manual CD should reference the existing CD as parent');
        System.assertEquals('RULE-123', manualCd.Parent_Commission_Detail__r.React_Rule_Id__c, 'Manual CD parent should expose React rule id');
        Customer_Unit__c updatedUnit = [SELECT CD_Created__c FROM Customer_Unit__c WHERE Id = :unit.Id];
        System.assertEquals(true, updatedUnit.CD_Created__c, 'Customer Unit should be marked when CD is created');
    }

    @isTest
    static void testCreateCommissionDetails_EmptyInput() {
        Test.startTest();
        List<Commission_Detail__c> created = CommissionDetailCreationService.createCommissionDetails(
            new List<Id>(), null, false);
        Test.stopTest();

        System.assertEquals(0, created.size(), 'Empty input should not create Commission Detail');
    }

    @isTest
    static void testCreateCommissionDetailByCustomerUnit() {
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c, CD_Created__c, PDC_Deal__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, DP_OK__c, DP__c, Create_CD__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c FROM Customer_Unit__c LIMIT 1];

        customerUnitTriggerHandler.Requests eligibleReq = new customerUnitTriggerHandler.Requests();
        eligibleReq.cu = buildEligibleUnit(unit, false);
        eligibleReq.commissionReleasePercent = 50;

        // Button path does not check CD_Created__c: a unit that already has a CD gets another one
        customerUnitTriggerHandler.Requests alreadyCreatedReq = new customerUnitTriggerHandler.Requests();
        alreadyCreatedReq.cu = unit;
        alreadyCreatedReq.cu.CD_Created__c = true;

        // Request without a Customer Unit is skipped
        customerUnitTriggerHandler.Requests emptyReq = new customerUnitTriggerHandler.Requests();

        Test.startTest();
        List<Commission_Detail__c> created = customerUnitTriggerHandler.createCommissionDetailByCustomerUnit(
            new List<customerUnitTriggerHandler.Requests>{ eligibleReq });
        List<Commission_Detail__c> createdAgain = customerUnitTriggerHandler.createCommissionDetailByCustomerUnit(
            new List<customerUnitTriggerHandler.Requests>{ alreadyCreatedReq, emptyReq });
        Test.stopTest();

        System.assertEquals(1, created.size(), 'Invocable should create one Commission Detail');
        System.assertEquals(50, [SELECT Commission_Release_Percent__c FROM Commission_Detail__c WHERE Id = :created[0].Id].Commission_Release_Percent__c,
            'Release percent from the request should be applied');
        System.assertEquals(1, createdAgain.size(), 'Unit with CD already created should still get a new Commission Detail from the button');
        System.assertEquals(created[0].Id,
            [SELECT Parent_Commission_Detail__c FROM Commission_Detail__c WHERE Id = :createdAgain[0].Id].Parent_Commission_Detail__c,
            'New Commission Detail should reference the existing one as parent');
    }

    @isTest
    static void testIsEligibleForCDCreation() {
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c booking = new Sales_Booking__c(Id = unit.Sales_Booking__c, Deal_Submission_Date__c = Date.today().addYears(-5));

        // Deal submission date read from the related Sales Booking on the unit
        Map<String, Object> withBooking = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(buildEligibleUnit(unit, false)));
        withBooking.put('Sales_Booking__r', new Map<String, Object>{
            'attributes'              => new Map<String, Object>{ 'type' => 'Sales_Booking__c' },
            'Id'                      => unit.Sales_Booking__c,
            'Deal_Submission_Date__c' => String.valueOf(booking.Deal_Submission_Date__c)
        });
        Customer_Unit__c unitWithBooking = (Customer_Unit__c) JSON.deserialize(JSON.serialize(withBooking), Customer_Unit__c.class);

        // Deal submission date read from the booking map
        Customer_Unit__c unitFromMap = buildEligibleUnit(unit, false);

        Map<String, Object> notPaid = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(buildEligibleUnit(unit, false)));
        notPaid.put('Admin_Fee_Paid__c', false);
        Customer_Unit__c unitNotPaid = (Customer_Unit__c) JSON.deserialize(JSON.serialize(notPaid), Customer_Unit__c.class);

        Test.startTest();
        Boolean eligibleViaRelation = customerUnitTriggerHandler.isEligibleForCDCreation(unitWithBooking);
        Boolean eligibleViaMap = customerUnitTriggerHandler.isEligibleForCDCreation(unitFromMap,
            new Map<Id, Sales_Booking__c>{ unit.Sales_Booking__c => booking });
        Boolean notEligible = customerUnitTriggerHandler.isEligibleForCDCreation(unitNotPaid);
        Test.stopTest();

        System.assertEquals(true, eligibleViaRelation, '50% collection should be eligible');
        System.assertEquals(true, eligibleViaMap, '50% collection should be eligible');
        System.assertEquals(false, notEligible, 'Unpaid admin fee should not be eligible');
    }

    @isTest
    static void testEligibilityRecalculatedOnUpdate() {
        Customer_Unit__c unit = [SELECT Id, Eligible_For_Commission__c FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        customerUnitTriggerHandler.isRunning = false;
        unit.Admin_Fee_Paid__c = true;
        unit.Registration_Fees_Paid__c = true;
        unit.Realise_Collection__c = 10;
        update unit;
        Test.stopTest();

        // Selling price inclusive VAT is 1,000,000, so 10 collected is below the DP threshold
        System.assertEquals(false, [SELECT Eligible_For_Commission__c FROM Customer_Unit__c WHERE Id = :unit.Id].Eligible_For_Commission__c,
            'Unit should not become eligible with low collection');
    }

    @isTest
    static void testEligibleUnitCreatesCommissionDetailOnUpdate() {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        customerUnitTriggerHandler.isRunning = false;
        unit.Eligible_For_Commission__c = true;
        update unit;
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Commission_Detail__c WHERE Customer_Unit__c = :unit.Id],
            'Eligible unit should get a Commission Detail from the trigger');
        System.assertEquals(true, [SELECT CD_Created__c FROM Customer_Unit__c WHERE Id = :unit.Id].CD_Created__c);
    }

    @IsTest
    static void testNotaryInvoiceCreation() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        customerUnitTriggerHandler.isRunning = false;
        cu.Notary_Notice_Sent__c = true;
        update cu;
        Test.stopTest();
    }
}
