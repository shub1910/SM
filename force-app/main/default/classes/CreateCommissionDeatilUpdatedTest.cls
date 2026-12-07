@isTest
public class CreateCommissionDeatilUpdatedTest {
	@TestSetup
    static void makeData() {
    
        Date todayDate = Date.today();
    
        /* ================= GL PERIOD ================= */
        insert new GL_Period_Master__c(
            PeriodStartDate__c = todayDate.addDays(-15),
            PeriodEndDate__c   = todayDate.addDays(15),
            Status__c          = 'Open',
            Name               = 'Test Open GL',
            Module__c          = 'GL'
        );
    
        /* ================= USER ================= */
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User u = new User(
            FirstName = 'Test',
            LastName  = 'User',
            Email     = 'test@test.com',
            Username  = 'test@test' + System.currentTimeMillis() + '.com',
            Alias     = 'tuser',
            TimeZoneSidKey = 'GMT',
            LocaleSidKey   = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;
    
        /* ================= RECORD TYPES ================= */
        Map<String, Id> schemeRTMap = new Map<String, Id>();
        for (RecordType rt : [
            SELECT Id, DeveloperName
            FROM RecordType
            WHERE SObjectType = 'Commission_Scheme__c'
            AND DeveloperName IN ('Internal_Commission', 'Bonus_Commission')
        ]) {
            schemeRTMap.put(rt.DeveloperName, rt.Id);
        }
    
        /* ================= COMMISSION SCHEMES ================= */
        insert new List<Commission_Scheme__c>{
            new Commission_Scheme__c(
                Status__c='Active', Scheme_Type__c='Direct Sales',
                RecordTypeId=schemeRTMap.get('Internal_Commission'),
                Is_Default__c=true, With_ROI__c=false,
                Discounted_Plan__c=false, is_100_Payment_Plan__c=false,
                Start_Date__c=todayDate.addDays(-6), End_Date__c=todayDate.addDays(5),
                X5_days__c=20, X28_days__c=-20,
                Property_Consultant__c=5, Prop_Con_With_broker__c=3,
                Sales_Director__c=3, VP_of_Sales__c=2,
                Individual_Broker__c=4, Corporate_Broker__c=6,
                Unit_type__c = 'Studio'
            ),
            new Commission_Scheme__c(
                Status__c='Active', Scheme_Type__c='Bonus Commission',
                RecordTypeId=schemeRTMap.get('Bonus_Commission'),
                Is_Default__c=true, With_ROI__c=false,
                Discounted_Plan__c=false, is_100_Payment_Plan__c=false,
                Start_Date__c=todayDate.addDays(-6), End_Date__c=todayDate.addDays(5),
                X5_days__c=20, X28_days__c=-20,
                Property_Consultant__c=5, Prop_Con_With_broker__c=6,
                Sales_Director__c=3, VP_of_Sales__c=2,
                Unit_type__c = 'Studio'
            )
        };
    
        /* ================= CORE DATA ================= */
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(2, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(2, true);
        Lead lead = TestDataFactoryClass.getLead();
        List<Building__c> buildingList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
    
        /* ================= AGENCY ================= */
        insert new Agency__c(
            Commission__c = 2,
            RecordTypeId = Schema.SObjectType.Agency__c
                .getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId(),
            Have_TRN__c = 'No'
        );
    
        /* ================= SALES BOOKINGS ================= */
        List<Sales_Booking__c> sbList =
            TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 3, true);
    
        String[] dealTypes = new String[]{'Indirect Sale', 'Direct Sale', 'Broker Sale',null };
    
            
        Agency__c agency = [SELECT Id FROM Agency__c LIMIT 1];
        for (Integer i = 0; i < sbList.size(); i++) {
            sbList[i].Sales_Executive_1__c = u.Id;
            sbList[i].Sales_Executive_2__c = u.Id;
            sbList[i].Sales_Executive_3__c = u.Id;
            sbList[i].DP_OK__c = true;
            sbList[i].Deal_Submission_Date__c = todayDate.addDays(-5);
            sbList[i].DP_Paid_Date__c = todayDate.addDays(28);
            sbList[i].Deal_Type__c = dealTypes[i];
            sbList[i].Agency__c = agency.Id;
        }
        update sbList;
    
        /* ================= INVENTORY ================= */
        List<Inventory__c> invList =
            TestDataFactoryClass.createInventoryRecords(4, projList[0].Id, buildingList[0].Id, false);
    
        for (Integer i = 0; i < invList.size(); i++) {
            if (Math.mod(i, 2) == 0){
                invList[i].Unit_Type__c = 'Studio';
            }
        }
        insert invList;
    
        /* ================= CUSTOMER UNITS ================= */
        List<Customer_Unit__c> cuList = new List<Customer_Unit__c>();
        for (Integer i = 0; i < sbList.size(); i++) {
            cuList.addAll(
                TestDataFactoryClass.createUnitRecord(
                    accList[0].Id, projList[0].Id, buildingList[0].Id,
                    invList[i].Id, sbList[i].Id, 1, true
                )
            );
        }
        for (Customer_Unit__c cu : cuList){ 
            cu.Selling_Price_Number__c = 1000;
            cu.Realise_Collection__c = 1000;
            cu.Status__c = 'Booked';
            cu.Admin_Fee_Paid__c = true;
            cu.Registration_Fees_Paid__c = true;
        }
        update cuList;
    
        /* ================= PAYMENT PLAN ================= */
        Test.startTest();
        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name='Test Payment Plan');
        insert paymentPlan;
        
        Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = cuList[0].Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c=true,
            Sales_Booking__c=sbList[0].Id
        );
        insert selectedPaymentPlan;
        
        List<Payment_Line_Item__c> pliList = new List<Payment_Line_Item__c>();
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            Paid_Amount_Number__c =1000,
            VAT__c = 0.00,
            Percent__c =31
        );
        pliList.add(pli);

  		Payment_Line_Item__c pli1 = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            Paid_Amount_Number__c =1000,
            VAT__c = 0.00,
            Percent__c =6
        );
        pliList.add(pli1);
        insert pliList;
        
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(cuList[0].Id, sbList[0].Id, 1, false);
        for(Invoice__c inv : invoiceList){
            inv.Validated__c=true;
            inv.Payment_Term__c = pli.Id;
            inv.Invoice_Description__c='DP';
            inv.Reversal_Invoice__c=false;
            inv.Invoice_Category__c='Actual';
            
        }
        insert invoiceList;
        List<Invoice_Item__c> invItemList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, false);
        invItemList[0].Paid_Amount__c = 1000;
        //insert invItemList;   
        Test.stopTest();
    }

   

    @IsTest
    static void testAfterInsertEvent() {
        List<Sales_Booking__c> sb = new List<Sales_Booking__c>();
        Sales_Booking__c salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c,Is_Only_Brokers_Deal__c, CreatedDate, 
                                            Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                            Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                            Sales_Executive_3__r.Department_Division__c,
                                            Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                            Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c,
                                            Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = null limit 1][0];
       	system.debug('salesBookingRec=='+salesBookingRec.DP_OK__c+'=='+salesBookingRec.DP_Paid_Amount__c+'=='+salesBookingRec.Selling_Price__c +'=='+((salesBookingRec.DP_Paid_Amount__c / salesBookingRec.Selling_Price__c) * 100));
        sb.add(salesBookingRec);
        Test.startTest();
        Customer_Unit__c customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:salesBookingRec.Id limit 1][0];
        Map<Id,Sales_Booking__c> sbMap = new Map<Id, Sales_Booking__c>([SELECT Id, Agency__r.RecordType.DeveloperName,Agency__r.Have_TRN__c,Agency__r.RecordTypeId,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c,
                                                                        Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                										Sales_Executive_3__r.Department_Division__c FROM Sales_Booking__c WHERE Id =: salesBookingRec.Id]);
        
        CreateCommissionDeatil.Requests req =  new CreateCommissionDeatil.Requests();
        req.salesBookingRec = salesBookingRec.id;
        req.customerUnitRec = customerUnitRec.id;
        req.isWithPDC=false;
        
        CreateCommissionDeatilUpdated.Requests req1 =  new CreateCommissionDeatilUpdated.Requests();
        req1.salesBookingRec = salesBookingRec;
        req1.customerUnitRec = customerUnitRec;
        req1.isWithPDC=false;
		req1.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.Requests req2 =  new CreateCommissionDeatilUpdated.Requests();
        req2.salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, 
                                CreatedDate, Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                Sales_Executive_3__r.Department_Division__c,
                                Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c, Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = 'Indirect Sale' limit 1][0];
        req2.customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:req2.salesBookingRec.Id limit 1][0];
        req2.isWithPDC=false;
        sbMap.put(req2.salesBookingRec.id,req2.salesBookingRec);
		req2.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.Requests req3 =  new CreateCommissionDeatilUpdated.Requests();
        req3.salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, 
                                CreatedDate, Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                Sales_Executive_3__r.Department_Division__c,
                                Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c, Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = 'Direct Sale' limit 1][0];
        req3.customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:req3.salesBookingRec.Id limit 1][0];
        req3.isWithPDC=false;
        sbMap.put(req3.salesBookingRec.id,req3.salesBookingRec);
		req3.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.Requests req4 =  new CreateCommissionDeatilUpdated.Requests();
        req4.salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, 
                                CreatedDate, Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                Sales_Executive_3__r.Department_Division__c,
                                Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c, Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = 'Broker Sale' limit 1][0];
        req4.customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:req4.salesBookingRec.Id limit 1][0];
        req4.isWithPDC=false;
        sbMap.put(req4.salesBookingRec.id,req4.salesBookingRec);
        req4.salesBookingMap = sbMap;
        
        CreateCommissionDeatilUpdated.commissionDetailCreation(new List<CreateCommissionDeatilUpdated.Requests>{req1, req2, req3, req4}, new Set<String>{'EXTERNAL'});
        
        
        salesBookingRec.Deal_type__c ='Broker Sale';
        update salesBookingRec;

        CreateCommissionDeatilUpdated.commissionDetailCreation(new List<CreateCommissionDeatilUpdated.Requests>{req1}, new Set<String>{'EXTERNAL'});
       
        salesBookingRec.Deal_type__c ='Broker Sale';
        update salesBookingRec;
        
        CreateCommissionDeatilUpdated.commissionDetailCreation(new List<CreateCommissionDeatilUpdated.Requests>{req1}, new Set<String>{'EXTERNAL'});
       
        salesBookingRec.Is_Only_Brokers_Deal__c =true;
        salesBookingRec.DP_OK__c=true;
        update salesBookingRec;
        Test.stopTest();
    }
    
    @IsTest
    static void testAfterInsertEvent1() {
        List<Sales_Booking__c> sb = new List<Sales_Booking__c>();
        Sales_Booking__c salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c,Is_Only_Brokers_Deal__c, CreatedDate, 
                                            Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                            Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                            Sales_Executive_3__r.Department_Division__c,
                                            Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                            Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c,
                                            Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = null limit 1][0];
       	system.debug('salesBookingRec=='+salesBookingRec.DP_OK__c+'=='+salesBookingRec.DP_Paid_Amount__c+'=='+salesBookingRec.Selling_Price__c +'=='+((salesBookingRec.DP_Paid_Amount__c / salesBookingRec.Selling_Price__c) * 100));
        sb.add(salesBookingRec);
        Test.startTest();
        Customer_Unit__c customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:salesBookingRec.Id limit 1][0];
        Map<Id,Sales_Booking__c> sbMap = new Map<Id, Sales_Booking__c>([SELECT Id, Agency__r.RecordType.DeveloperName,Agency__r.Have_TRN__c,Agency__r.RecordTypeId,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c,
                                                                        Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                										Sales_Executive_3__r.Department_Division__c FROM Sales_Booking__c WHERE Id =: salesBookingRec.Id]);
        
        CreateCommissionDeatil.Requests req =  new CreateCommissionDeatil.Requests();
        req.salesBookingRec = salesBookingRec.id;
        req.customerUnitRec = customerUnitRec.id;
        req.isWithPDC=false;
        
        CreateCommissionDeatilUpdated.Requests req1 =  new CreateCommissionDeatilUpdated.Requests();
        req1.salesBookingRec = salesBookingRec;
        req1.customerUnitRec = customerUnitRec;
        req1.isWithPDC=false;
		req1.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.Requests req2 =  new CreateCommissionDeatilUpdated.Requests();
        req2.salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, 
                                CreatedDate, Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                Sales_Executive_3__r.Department_Division__c,
                                Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c, Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = 'Indirect Sale' limit 1][0];
        req2.customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:req2.salesBookingRec.Id limit 1][0];
        req2.isWithPDC=false;
        sbMap.put(req2.salesBookingRec.id,req2.salesBookingRec);
		req2.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.Requests req3 =  new CreateCommissionDeatilUpdated.Requests();
        req3.salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, 
                                CreatedDate, Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                Sales_Executive_3__r.Department_Division__c,
                                Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c, Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = 'Direct Sale' limit 1][0];
        req3.customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:req3.salesBookingRec.Id limit 1][0];
        req3.isWithPDC=false;
        sbMap.put(req3.salesBookingRec.id,req3.salesBookingRec);
		req3.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.Requests req4 =  new CreateCommissionDeatilUpdated.Requests();
        req4.salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, 
                                CreatedDate, Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                Sales_Executive_3__r.Department_Division__c,
                                Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c, Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = 'Broker Sale' limit 1][0];
        req4.customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:req4.salesBookingRec.Id limit 1][0];
        req4.isWithPDC=false;
        sbMap.put(req4.salesBookingRec.id,req4.salesBookingRec);
        req4.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.commissionDetailCreation(new List<CreateCommissionDeatilUpdated.Requests>{req1, req2, req3, req4}, new Set<String>{'EXTERNAL'});
        
        Test.stopTest();
    }
    
    @IsTest
    static void testAfterInsertEvent2() {
        List<Sales_Booking__c> sb = new List<Sales_Booking__c>();
        Sales_Booking__c salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c,Is_Only_Brokers_Deal__c, CreatedDate, 
                                            Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                            Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                            Sales_Executive_3__r.Department_Division__c,
                                            Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                            Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c,
                                            Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = null limit 1][0];
       	
        system.debug('salesBookingRec=='+salesBookingRec.DP_OK__c+'=='+salesBookingRec.DP_Paid_Amount__c+'=='+salesBookingRec.Selling_Price__c +'=='+((salesBookingRec.DP_Paid_Amount__c / salesBookingRec.Selling_Price__c) * 100));
        sb.add(salesBookingRec);
        Test.startTest();
        Customer_Unit__c customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:salesBookingRec.Id limit 1][0];
        /*Map<Id,Sales_Booking__c> sbMap = new Map<Id, Sales_Booking__c>([SELECT Id, Agency__r.RecordType.DeveloperName,Agency__r.Have_TRN__c,Agency__r.RecordTypeId,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c,
                                                                        Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                										Sales_Executive_3__r.Department_Division__c FROM Sales_Booking__c WHERE Id =: salesBookingRec.Id]);
        */
        Map<Id,Sales_Booking__c> sbMap = new Map<Id,Sales_Booking__c>();
        sbMap.put(salesBookingRec.Id,salesBookingRec);
        CreateCommissionDeatilUpdated.Requests req1 =  new CreateCommissionDeatilUpdated.Requests();
        req1.salesBookingRec = salesBookingRec;
        req1.customerUnitRec = customerUnitRec;
        req1.isWithPDC=false;
		req1.salesBookingMap = sbMap;
        salesBookingRec.Deal_type__c ='Broker Sale';
        update salesBookingRec;
        
        CreateCommissionDeatilUpdated.commissionDetailCreation(new List<CreateCommissionDeatilUpdated.Requests>{req1}, new Set<String>{'EXTERNAL'});
        Test.stopTest();
    }
    
    @IsTest
    static void testAfterInsertEvent3() {
        List<Sales_Booking__c> sb = new List<Sales_Booking__c>();
        Sales_Booking__c salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c,Is_Only_Brokers_Deal__c, CreatedDate, 
                                            Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                            Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                            Sales_Executive_3__r.Department_Division__c,
                                            Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                            Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c,
                                            Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = null limit 1][0];
       	
        system.debug('salesBookingRec=='+salesBookingRec.DP_OK__c+'=='+salesBookingRec.DP_Paid_Amount__c+'=='+salesBookingRec.Selling_Price__c +'=='+((salesBookingRec.DP_Paid_Amount__c / salesBookingRec.Selling_Price__c) * 100));
        sb.add(salesBookingRec);
        salesBookingRec.Is_Only_Brokers_Deal__c = true;
        Test.startTest();
        update salesbookingrec;
        
        Customer_Unit__c customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:salesBookingRec.Id limit 1][0];

		Applied_Discount__c appDisc = new Applied_Discount__c(Customer_Unit__c = customerUnitRec.id);
		insert appDisc;    
        
        Map<Id,Sales_Booking__c> sbMap = new Map<Id,Sales_Booking__c>();
        sbMap.put(salesBookingRec.Id,salesBookingRec);
        CreateCommissionDeatilUpdated.Requests req1 =  new CreateCommissionDeatilUpdated.Requests();
        req1.salesBookingRec = salesBookingRec;
        req1.customerUnitRec = customerUnitRec;
        req1.isWithPDC=false;
		req1.salesBookingMap = sbMap;
		
        salesBookingRec.Deal_type__c ='Broker Sale';
        update salesBookingRec;
        

        
        CreateCommissionDeatilUpdated.commissionDetailCreation(new List<CreateCommissionDeatilUpdated.Requests>{req1}, new Set<String>{'EXTERNAL'});
        Test.stopTest();
    }
    
    @IsTest
    static void testAfterInsertEvent4() {
        List<Sales_Booking__c> sb = new List<Sales_Booking__c>();
        Sales_Booking__c salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c,Is_Only_Brokers_Deal__c, CreatedDate, 
                                            Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                            Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                            Sales_Executive_3__r.Department_Division__c,
                                            Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                            Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c,
                                            Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = null limit 1][0];
       	
        system.debug('salesBookingRec=='+salesBookingRec.DP_OK__c+'=='+salesBookingRec.DP_Paid_Amount__c+'=='+salesBookingRec.Selling_Price__c +'=='+((salesBookingRec.DP_Paid_Amount__c / salesBookingRec.Selling_Price__c) * 100));
        sb.add(salesBookingRec);
        Test.startTest();
        Customer_Unit__c customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:salesBookingRec.Id limit 1][0];
        /*Map<Id,Sales_Booking__c> sbMap = new Map<Id, Sales_Booking__c>([SELECT Id, Agency__r.RecordType.DeveloperName,Agency__r.Have_TRN__c,Agency__r.RecordTypeId,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c,
                                                                        Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                										Sales_Executive_3__r.Department_Division__c FROM Sales_Booking__c WHERE Id =: salesBookingRec.Id]);
        */
        Map<Id,Sales_Booking__c> sbMap = new Map<Id,Sales_Booking__c>();
        sbMap.put(salesBookingRec.Id,salesBookingRec);
        CreateCommissionDeatilUpdated.Requests req1 =  new CreateCommissionDeatilUpdated.Requests();
        req1.salesBookingRec = salesBookingRec;
        req1.customerUnitRec = customerUnitRec;
        req1.isWithPDC=false;
		req1.salesBookingMap = sbMap;
        salesBookingRec.Deal_type__c ='Broker Sale';
        salesbookingrec.Unregistered_Agency_Name__c = 'test agencyyy';
        
        update salesBookingRec;
        
        

        
        CreateCommissionDeatilUpdated.commissionDetailCreation(new List<CreateCommissionDeatilUpdated.Requests>{req1}, new Set<String>{'EXTERNAL'});
        Test.stopTest();
    }
    
        @isTest
    public static void testBonus() {
        List<Sales_Booking__c> sb = new List<Sales_Booking__c>();
        Sales_Booking__c salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c,Is_Only_Brokers_Deal__c, CreatedDate, 
                                            Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                            Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                            Sales_Executive_3__r.Department_Division__c,
                                            Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                            Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c,
                                            Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = null limit 1][0];
       	system.debug('salesBookingRec=='+salesBookingRec.DP_OK__c+'=='+salesBookingRec.DP_Paid_Amount__c+'=='+salesBookingRec.Selling_Price__c +'=='+((salesBookingRec.DP_Paid_Amount__c / salesBookingRec.Selling_Price__c) * 100));
        sb.add(salesBookingRec);
        Test.startTest();
        Customer_Unit__c customerUnitRecTest = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:salesBookingRec.Id limit 1][0];
        
        Customer_Unit__c cu = new Customer_Unit__c(
            Id = customerUnitRecTest.Id, 
            Selling_Price_Number__c = 100,
            Realise_Collection__c = 1000,
            Status__c = 'Booked',
            Admin_Fee_Paid__c = true,
            Registration_Fees_Paid__c = true
        );
        update cu;
        
        salesBookingRec.Agency__c = [SELECT Id FROM Agency__c LIMIT 1].Id;
        update salesBookingRec;
        
        Invoice__c dpInvoice = new Invoice__c(
            Invoice_Description__c = 'DP',
            Reversal_Invoice__c = false,
            Invoice_Category__c = 'Actual',
            Customer_Unit__c = cu.Id,
            Validated__c = true
        );
        insert dpInvoice;
        
        Invoice_Item__c it = new Invoice_Item__c(Invoice__c = dpInvoice.Id, Paid_Amount__c = 100);
        insert it;
        
		Customer_Unit__c customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:salesBookingRec.Id limit 1][0];

        Map<Id,Sales_Booking__c> sbMap = new Map<Id, Sales_Booking__c>([SELECT Id, Agency__r.RecordType.DeveloperName,Agency__r.Have_TRN__c,Agency__r.RecordTypeId,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c,
                                                                        Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                										Sales_Executive_3__r.Department_Division__c FROM Sales_Booking__c WHERE Id =: salesBookingRec.Id]);
        
        CreateCommissionDeatil.Requests req =  new CreateCommissionDeatil.Requests();
        req.salesBookingRec = salesBookingRec.id;
        req.customerUnitRec = customerUnitRec.id;
        req.isWithPDC=false;
        
        CreateCommissionDeatilUpdated.Requests req1 =  new CreateCommissionDeatilUpdated.Requests();
        req1.salesBookingRec = salesBookingRec;
        req1.customerUnitRec = customerUnitRec;
        req1.isWithPDC=false;
		req1.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.Requests req2 =  new CreateCommissionDeatilUpdated.Requests();
        req2.salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, 
                                CreatedDate, Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                Sales_Executive_3__r.Department_Division__c,
                                Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c, Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = 'Indirect Sale' limit 1][0];
        req2.customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:req2.salesBookingRec.Id limit 1][0];
        req2.isWithPDC=false;
        sbMap.put(req2.salesBookingRec.id,req2.salesBookingRec);
		req2.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.Requests req3 =  new CreateCommissionDeatilUpdated.Requests();
        req3.salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, 
                                CreatedDate, Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                Sales_Executive_3__r.Department_Division__c,
                                Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c, Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = 'Direct Sale' limit 1][0];
        req3.customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:req3.salesBookingRec.Id limit 1][0];
        req3.isWithPDC=false;
        sbMap.put(req3.salesBookingRec.id,req3.salesBookingRec);
		req3.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.Requests req4 =  new CreateCommissionDeatilUpdated.Requests();
        req4.salesBookingRec = [SELECT Id,DP_OK__c,DP_Paid_Amount__c ,Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, 
                                CreatedDate, Sales_Executive_1__c,Sales_Manager__c,Head_of_Sales__c, 
                                Sales_Executive_1__r.Department_Division__c,Sales_Executive_2__r.Department_Division__c,
                                Sales_Executive_3__r.Department_Division__c,
                                Sales_Executive_2__c, Sales_Manager_2__c,Head_of_Sales_2__c,Chief_Sales_Officer__c,
                                Sales_Executive_3__c, Sales_Manager_3__c,Head_of_Sales_3__c, Unregistered_Agency_Name__c,Agency__r.RecordType.DeveloperName, Agency__c, Agency__r.Commission__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,Deal_Exception_Request__c,Deal_Exception_Request__r.Agent_Commission_Percentage__c,Deal_Exception_Request__r.Commission_as_Discount_Percentage__c, Commission_Created__c,Exceptional_Commission_Pricing__c from Sales_Booking__c Where Deal_Type__c = 'Broker Sale' limit 1][0];
        req4.customerUnitRec = [SELECT Id,Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c, PDC_Deal__c, Selling_Price_Inclusive_VAT__c, Realise_Collection__c, Unit_Active__c, Admin_Fee_Paid__c, Registration_Fees_Paid__c, Sales_Booking__r.Deal_Submission_Date__c, (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false) FROM Customer_Unit__c where Sales_Booking__c=:req4.salesBookingRec.Id limit 1][0];
        req4.isWithPDC=false;
        sbMap.put(req4.salesBookingRec.id,req4.salesBookingRec);
        req4.salesBookingMap = sbMap;
        
        CreateCommissionDeatilUpdated.Requests req5 = new CreateCommissionDeatilUpdated.Requests();
        req5.salesBookingRec = salesBookingRec;
        req5.customerUnitRec = null;
        req5.isWithPDC = false;
        req5.salesBookingMap = sbMap;
        
        CreateCommissionDeatilUpdated.Requests req6 = new CreateCommissionDeatilUpdated.Requests();
        req6.salesBookingRec = salesBookingRec;
        req6.customerUnitRec = customerUnitRec;
        req6.isWithPDC = true;
        req6.salesBookingMap = sbMap;

        CreateCommissionDeatilUpdated.commissionDetailCreation(new List<CreateCommissionDeatilUpdated.Requests>{req1, req2, req3, req4, req6}, new Set<String>{'EXTERNAL'});
        
        
        salesBookingRec.Deal_type__c ='Broker Sale';
        update salesBookingRec;

        CreateCommissionDeatilUpdated.commissionDetailCreation(new List<CreateCommissionDeatilUpdated.Requests>{req1}, new Set<String>{'EXTERNAL'});



    }

    // Full role hierarchy (SM / VP / CSO for every executive), Deal Exception Request percent and unregistered agency
    @isTest
    static void testRoleHierarchyAndDealExceptionWithUnregisteredAgency() {
        Id userId = [SELECT Sales_Executive_1__c FROM Sales_Booking__c WHERE Deal_Type__c = null LIMIT 1].Sales_Executive_1__c;
        Sales_Booking__c salesBookingRec = [SELECT Id, DP_OK__c, DP_Paid_Amount__c, Selling_Price__c, Sales_Category__c, Is_Only_Brokers_Deal__c, CreatedDate,
                                            Sales_Executive_1__c, Sales_Manager__c, Head_of_Sales__c,
                                            Sales_Executive_2__c, Sales_Manager_2__c, Head_of_Sales_2__c, Chief_Sales_Officer__c,
                                            Sales_Executive_3__c, Sales_Manager_3__c, Head_of_Sales_3__c,
                                            Unregistered_Agency_Name__c, Agency__c, Project__c, Deal_Submission_Date__c, DP_Paid_Date__c, Deal_Type__c,
                                            Deal_Exception_Request__c, Commission_Created__c, Exceptional_Commission_Pricing__c
                                            FROM Sales_Booking__c WHERE Deal_Type__c = null LIMIT 1];
        // In-memory only: no agency, an unregistered agency name and the full sales hierarchy
        salesBookingRec.Agency__c = null;
        salesBookingRec.Unregistered_Agency_Name__c = 'Unregistered Agency';
        salesBookingRec.Sales_Manager__c = userId;
        salesBookingRec.Head_of_Sales__c = userId;
        salesBookingRec.Sales_Manager_2__c = userId;
        salesBookingRec.Head_of_Sales_2__c = userId;
        salesBookingRec.Sales_Manager_3__c = userId;
        salesBookingRec.Head_of_Sales_3__c = userId;
        salesBookingRec.Chief_Sales_Officer__c = userId;
        salesBookingRec.DP_Paid_Date__c = salesBookingRec.Deal_Submission_Date__c.addDays(10);

        Id derId = Id.valueOf(Schema.SObjectType.Deal_Exception_Request__c.getKeyPrefix() + '000000000001');
        salesBookingRec.Deal_Exception_Request__c = derId;

        Sales_Booking__c sbLat = [SELECT Id, Agency__r.RecordTypeId, Agency__r.Have_TRN__c,
                                  Sales_Executive_1__r.Department_Division__c, Sales_Executive_2__r.Department_Division__c,
                                  Sales_Executive_3__r.Department_Division__c
                                  FROM Sales_Booking__c WHERE Id = :salesBookingRec.Id];
        Map<String, Object> sbLatFields = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(sbLat));
        sbLatFields.put('Deal_Exception_Request__c', derId);
        sbLatFields.put('Deal_Exception_Request__r', new Map<String, Object>{
            'attributes'                           => new Map<String, Object>{ 'type' => 'Deal_Exception_Request__c' },
            'Id'                                   => derId,
            'Agent_Commission_Percentage__c'       => 5,
            'Commission_as_Discount_Percentage__c' => 1
        });
        sbLat = (Sales_Booking__c) JSON.deserialize(JSON.serialize(sbLatFields), Sales_Booking__c.class);

        CreateCommissionDeatilUpdated.Requests req = new CreateCommissionDeatilUpdated.Requests();
        req.salesBookingRec = salesBookingRec;
        req.customerUnitRec = [SELECT Id, Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c,
                               (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false)
                               FROM Customer_Unit__c WHERE Sales_Booking__c = :salesBookingRec.Id LIMIT 1];
        req.isWithPDC = false;
        req.salesBookingMap = new Map<Id, Sales_Booking__c>{ salesBookingRec.Id => sbLat };

        Test.startTest();
        // Single-argument overload creates every line type
        List<Commission_Detail__c> created = CreateCommissionDeatilUpdated.commissionDetailCreation(
            new List<CreateCommissionDeatilUpdated.Requests>{ req });
        Test.stopTest();

        Commission_Detail__c brokerCd;
        for (Commission_Detail__c cd : created) {
            if (cd.Commission_Category__c == 'External Commission') {
                brokerCd = cd;
            }
        }
        System.assertNotEquals(null, brokerCd, 'An external (broker) Commission Detail should be built');
        System.assertEquals(4, brokerCd.Broker_Commission_Percent__c, 'Broker percent = agent percent - commission as discount');
        System.assertEquals('Unregistered Agency', brokerCd.Unregistered_Agency__c);
    }

}
