@isTest
public class FurniturePackageHelperTest {
    @testSetup
    static void setupData(){
        Project__c proj = new Project__c(Name='Test Project');
        insert proj;

        Account acc = new Account(Name='Test Account');
        insert acc;

        Sales_Booking__c sb = new Sales_Booking__c(Project__c = proj.Id, Account__c = acc.Id, Deal_Status__c = 'Sold');
        insert sb;

        Inventory__c inv = new Inventory__c(Unit_Name__c='Test Inventory');
        insert inv;

        Payment_Milestones__c dateBased = new Payment_Milestones__c(Type__c = 'Date Based', Months__c = 0, Active__c = true,Event_Type__c = 'Months');
        insert dateBased;

    }

    @isTest
    static void testCreateFurniturePaymentPlan_IsMyAvailabilityTrue(){
        
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Inventory__c inv = [SELECT Id FROM Inventory__c LIMIT 1];

        Furniture_Package__c fp = new Furniture_Package__c(Name='FP Test', Price__c = 1500, VAT__c = 5);
        insert fp;

        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id, Inventory__c = inv.Id, Furniture_Package__c = fp.Id);
        insert cu;

        Test.startTest();
        FurniturePackageHelper.createFurniturePaymentPlan(new List<Customer_Unit__c>{cu}, null, true);
        Test.stopTest();

        List<Selected_Payment_Plan__c> spps = [SELECT Id, Discount__c, Furniture_Package_Total_Amount__c, VAT_Percent__c FROM Selected_Payment_Plan__c WHERE Customer_Unit__c = :cu.Id];
        Selected_Payment_Plan__c spp = spps[0];
       
        List<Payment_Line_Item__c> plis = [SELECT Id, Installment__c, Due_Amount__c, VAT_Rate__c, Payment_Date__c FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__c = :spp.Id];
        Payment_Line_Item__c pli = plis[0];
    }

    @isTest
    static void testCreateFurniturePaymentPlan_WithCustomFurniturePP(){
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Inventory__c inv = [SELECT Id FROM Inventory__c LIMIT 1];
        Payment_Milestones__c milestone = [SELECT Id FROM Payment_Milestones__c WHERE Months__c = 0 LIMIT 1];

        Furniture_Package__c fp = new Furniture_Package__c(Name='FP Test 2', Price__c = 2000, VAT__c = 10);
        insert fp;

        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id, Inventory__c = inv.Id, Furniture_Package__c = fp.Id);
        insert cu;

        FurniturePackageHelper.cls_FurniturePP customPP = new FurniturePackageHelper.cls_FurniturePP();
        customPP.instal = 'I001';
        customPP.dueType = 'Date Based';
        customPP.dueDate = Date.today().addDays(10);
        customPP.percentage = 50;
        customPP.payMil = milestone.Id;
        customPP.amount = 500;
        customPP.totFPPrice = 1000;
        customPP.discPer = 10;
        customPP.furVAT = 5;

        Map<Id, List<FurniturePackageHelper.cls_FurniturePP>> ppMap = new Map<Id, List<FurniturePackageHelper.cls_FurniturePP>>();
        ppMap.put(inv.Id, new List<FurniturePackageHelper.cls_FurniturePP>{customPP});

        Test.startTest();
        FurniturePackageHelper.createFurniturePaymentPlan(new List<Customer_Unit__c>{cu}, ppMap, false);
        Test.stopTest();

        List<Selected_Payment_Plan__c> spps = [SELECT Id, Discount__c, Furniture_Package_Total_Amount__c, VAT_Percent__c FROM Selected_Payment_Plan__c WHERE Customer_Unit__c = :cu.Id];
        System.assertEquals(1, spps.size(), 'One selected payment plan should be created');
        Selected_Payment_Plan__c spp = spps[0];
        System.assertEquals(customPP.totFPPrice, spp.Furniture_Package_Total_Amount__c, 'Total amount should match totFPPrice from custom PP');
        System.assertEquals(customPP.furVAT, spp.VAT_Percent__c, 'VAT percent should match furVAT from custom PP');
        System.assertEquals(customPP.discPer, spp.Discount__c, 'Discount should match discPer from custom PP');

        List<Payment_Line_Item__c> plis = [SELECT Id, Installment__c, Percent__c, Due_Type__c, Due_Amount__c, VAT_Rate__c, Payment_Date__c FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__c = :spp.Id];
        System.assertEquals(1, plis.size(), 'One payment line item should be created from custom PP');
        Payment_Line_Item__c pli = plis[0];
        System.assertEquals(customPP.instal, pli.Installment__c, 'Installment should match custom PP instal');
        System.assertEquals(customPP.percentage, pli.Percent__c, 'Percent should match custom PP percentage');
        System.assertEquals(customPP.amount, pli.Due_Amount__c, 'Due amount should match custom PP amount');
        System.assertEquals(Date.today(), pli.Payment_Date__c, 'Payment date should be today when milestone is in Months__c=0 set');
    }
}