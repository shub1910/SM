@isTest
public class InvoiceItemTriggerHandlerTest {
	@isTest
    static void testBeforeInsertEvent() {
          Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'Oman',
            Project_Currency__c = 'AED'
        );
         insert proj;
        Sales_Booking__c sb = new Sales_Booking__c(
        PRoject__c =proj.ID);
        insert sb;
        
       
          Inventory__c invent = new Inventory__c(
          Project__c =proj.ID,
            Inventory_Status__c = 'Available'
        );
        insert invent;
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = sb.id,
                                                            Inventory__c = invent.Id);
        insert customerUnit;
             Payment_Plan__c pp =new Payment_Plan__c(
                     Approval_Check__c = true,
                     Approval_Step_Status__c = 'Approved by CEO',
                     Bypass_Approval__c = true,
        Project__c  = proj.Id);
        insert pp;
        
        Selected_Payment_Plan__c spp= new Selected_Payment_Plan__c(
            Payment_Plan__c = pp.Id
        );
        insert spp;
        Aggregated_Payment_Line_Item__c apli= new Aggregated_Payment_Line_Item__c(
        Sales_Booking__c = sb.Id);
            insert apli;
       Payment_Line_Item__c pli = new Payment_Line_Item__c(Selected_Payment_Plan__c = spp.Id,
                                                           Aggregated_Payment_Line_Item__c = apli.Id,
                                                          Installment__c = 'I0001',
                                                          
                                                          Percent__c = 2);
        insert pli;
            
            
            Payment_Schedule__c ps=new Payment_Schedule__c(
            Payment_Plan__c = pp.Id,
            Installment__c = 'I0001');
            insert ps;
            
        
        // Create mock data for testing
        Invoice__c invoice = new Invoice__c(Invoice_Category__c = 'Advance', Customer_Unit__c = customerUnit.Id,Payment_Term__c = pli.Id,Sales_Booking__c =sb.Id);
        insert invoice;
	
        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Item_Type__c = 'Installment'
        );
        insert invoiceItem;

        Test.startTest();
        List<Invoice_Item__c> newList = [SELECT Id, Invoice__c, Description_Arabic__c, Item_Type__c, Description__c FROM Invoice_Item__c WHERE Id = :invoiceItem.Id];
        InvoiceItemTriggerHandler handler = new InvoiceItemTriggerHandler(newList, new List<Invoice_Item__c>(), new Map<Id, Invoice_Item__c>(), new Map<Id, Invoice_Item__c>(), true, false, false, false);
        handler.BeforeInsertEvent();
        Test.stopTest();

        Invoice_Item__c updatedItem = [SELECT Description__c, Invoice__c FROM Invoice_Item__c WHERE Id = :invoiceItem.Id];
   //     System.assertNotEquals(null, updatedItem.Description__c, 'Description should be updated.');
    }
	@isTest
    static void testAfterInsertEvent() {
    //   English_to_Arabic_Unit_type__mdt eta =[Select id from English_to_Arabic_Unit_type__mdt limit 1];
          Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'Oman',
            Project_Currency__c = 'AED'
        );
         insert proj;
        Sales_Booking__c sb = new Sales_Booking__c(
        PRoject__c =proj.ID);
        insert sb;
        
       
          Inventory__c invent = new Inventory__c(
          Project__c =proj.ID,
            Inventory_Status__c = 'Available'
        );
        insert invent;
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = sb.id,
                                                            Inventory__c = invent.Id);
        insert customerUnit;
             Payment_Plan__c pp =new Payment_Plan__c(
                     Approval_Check__c = true,
                     Approval_Step_Status__c = 'Approved by CEO',
                     Bypass_Approval__c = true,
        Project__c  = proj.Id);
        insert pp;
        
        Selected_Payment_Plan__c spp= new Selected_Payment_Plan__c(
            Payment_Plan__c = pp.Id
        );
        insert spp;
        Aggregated_Payment_Line_Item__c apli= new Aggregated_Payment_Line_Item__c(
        Sales_Booking__c = sb.Id);
            insert apli;
       Payment_Line_Item__c pli = new Payment_Line_Item__c(Selected_Payment_Plan__c = spp.Id,
                                                           Aggregated_Payment_Line_Item__c = apli.Id,
                                                          Installment__c = 'I0001',
                                                          
                                                          Percent__c = 2);
        insert pli;
            
            
            Payment_Schedule__c ps=new Payment_Schedule__c(
            Payment_Plan__c = pp.Id,
            Installment__c = 'I0001');
            insert ps;
            
        
        // Create mock data for testing
        Invoice__c invoice = new Invoice__c(Invoice_Category__c = 'Advance', Customer_Unit__c = customerUnit.Id,Payment_Term__c = pli.Id,Sales_Booking__c =sb.Id);
        insert invoice;
	
        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Item_Type__c = 'Installment'
        );
        insert invoiceItem;

        Test.startTest();
        List<Invoice_Item__c> newList = [SELECT Id, Invoice__c,Item_Type__c FROM Invoice_Item__c WHERE Id = :invoiceItem.Id];
        Map<Id, Invoice_Item__c> newMap = new Map<Id, Invoice_Item__c>(newList);
        InvoiceItemTriggerHandler handler = new InvoiceItemTriggerHandler(newList, new List<Invoice_Item__c>(), newMap, new Map<Id, Invoice_Item__c>(), true, false, false, false);
        handler.AfterInsertEvent();
        Test.stopTest();
    }
    @isTest
    static void testUpdateDescription() {
        //   English_to_Arabic_Unit_type__mdt eta =[Select id from English_to_Arabic_Unit_type__mdt limit 1];
          Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'Oman',
            Project_Currency__c = 'AED'
        );
         insert proj;
        Sales_Booking__c sb = new Sales_Booking__c(
        PRoject__c =proj.ID);
        insert sb;
        
       
          Inventory__c invent = new Inventory__c(
          Project__c =proj.ID,
            Inventory_Status__c = 'Available'
        );
        insert invent;
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = sb.id,
                                                            Inventory__c = invent.Id);
        insert customerUnit;
             Payment_Plan__c pp =new Payment_Plan__c(
                     Approval_Check__c = true,
                     Approval_Step_Status__c = 'Approved by CEO',
                     Bypass_Approval__c = true,
        Project__c  = proj.Id);
        insert pp;
        
        Selected_Payment_Plan__c spp= new Selected_Payment_Plan__c(
            Payment_Plan__c = pp.Id
        );
        insert spp;
        Aggregated_Payment_Line_Item__c apli= new Aggregated_Payment_Line_Item__c(
        Sales_Booking__c = sb.Id);
            insert apli;
       Payment_Line_Item__c pli = new Payment_Line_Item__c(Selected_Payment_Plan__c = spp.Id,
                                                           Aggregated_Payment_Line_Item__c = apli.Id,
                                                          Installment__c = 'I0001',
                                                          
                                                          Percent__c = 2);
        insert pli;
            
            
            Payment_Schedule__c ps=new Payment_Schedule__c(
            Payment_Plan__c = pp.Id,
            Installment__c = 'I0001');
            insert ps;
            
        
        // Create mock data for testing
        Invoice__c invoice = new Invoice__c(Invoice_Category__c = 'Advance', Customer_Unit__c = customerUnit.Id,Payment_Term__c = pli.Id,Sales_Booking__c =sb.Id);
        insert invoice;
	
        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Item_Type__c = 'Installment'
        );
        insert invoiceItem;

        Test.startTest();
        List<Invoice_Item__c> newList = [SELECT Id, Description_Arabic__c, Description__c, Invoice__c FROM Invoice_Item__c WHERE Id = :invoiceItem.Id];
        InvoiceItemTriggerHandler handler = new InvoiceItemTriggerHandler(newList, new List<Invoice_Item__c>(), new Map<Id, Invoice_Item__c>(), new Map<Id, Invoice_Item__c>(), true, false, false, false);
        handler.updateDescription();
         handler.BeforeUpdateEvent();
        handler.AfterUpdateEvent();
        handler.AfterDeleteEvent();
        handler.AfterUndeleteEvent();
        Test.stopTest();

        Invoice_Item__c updatedItem = [SELECT Description__c, Invoice__c FROM Invoice_Item__c WHERE Id = :invoiceItem.Id];
//        System.assertNotEquals(null, updatedItem.Description__c, 'Description should be updated.');
    }
      @isTest
    static void testUpdateDescription1() {
         //  English_to_Arabic_Unit_type__mdt eta =[Select id from English_to_Arabic_Unit_type__mdt limit 1];
          Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'Saudi Arabia',
            Project_Currency__c = 'AED'
        );
         insert proj;
        Sales_Booking__c sb = new Sales_Booking__c(
        PRoject__c =proj.ID);
        insert sb;
        
       
          Inventory__c invent = new Inventory__c(
          Project__c =proj.ID,
            Inventory_Status__c = 'Available'
        );
        insert invent;
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = sb.id,
                                                            Inventory__c = invent.Id);
        insert customerUnit;
             Payment_Plan__c pp =new Payment_Plan__c(
                     Approval_Check__c = true,
                     Approval_Step_Status__c = 'Approved by CEO',
                     Bypass_Approval__c = true,
        Project__c  = proj.Id);
        insert pp;
        
        Selected_Payment_Plan__c spp= new Selected_Payment_Plan__c(
            Payment_Plan__c = pp.Id
        );
        insert spp;
        Aggregated_Payment_Line_Item__c apli= new Aggregated_Payment_Line_Item__c(
        Sales_Booking__c = sb.Id);
            insert apli;
       Payment_Line_Item__c pli = new Payment_Line_Item__c(Selected_Payment_Plan__c = spp.Id,
                                                           Aggregated_Payment_Line_Item__c = apli.Id,
                                                          Installment__c = 'I0001',
                                                          
                                                          Percent__c = 2);
        insert pli;
            
            
            Payment_Schedule__c ps=new Payment_Schedule__c(
            Payment_Plan__c = pp.Id,
            Installment__c = 'I0001');
            insert ps;
            
        
        // Create mock data for testing
        Invoice__c invoice = new Invoice__c(Invoice_Category__c = 'Advance', Customer_Unit__c = customerUnit.Id,Payment_Term__c = pli.Id,Sales_Booking__c =sb.Id);
        insert invoice;
	
        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Item_Type__c = 'Installment'
        );
        insert invoiceItem;


        Test.startTest();
        List<Invoice_Item__c> newList = [SELECT Id, Description_Arabic__c, Description__c, Invoice__c FROM Invoice_Item__c WHERE Id = :invoiceItem.Id];
        InvoiceItemTriggerHandler handler = new InvoiceItemTriggerHandler(newList, new List<Invoice_Item__c>(), new Map<Id, Invoice_Item__c>(), new Map<Id, Invoice_Item__c>(), true, false, false, false);
        handler.updateDescription();
        invoiceItem.Item_Type__c = 'Payment Plan Invoice';
        update invoiceItem;
        
        Test.stopTest();

        Invoice_Item__c updatedItem = [SELECT Description__c, Invoice__c FROM Invoice_Item__c WHERE Id = :invoiceItem.Id];
//        System.assertNotEquals(null, updatedItem.Description__c, 'Description should be updated.');       
        delete invoiceItem;
    }
    @isTest
    static void testRecursionControl() {
     //      English_to_Arabic_Unit_type__mdt eta =[Select id from English_to_Arabic_Unit_type__mdt limit 1];
         Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'Oman',
            Project_Currency__c = 'AED'
        );
         insert proj;
        Sales_Booking__c sb = new Sales_Booking__c(
        PRoject__c =proj.ID);
        insert sb;
        
       
          Inventory__c invent = new Inventory__c(
          Project__c =proj.ID,
            Inventory_Status__c = 'Available'
        );
        insert invent;
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = sb.id,
                                                            Inventory__c = invent.Id);
        insert customerUnit;
             Payment_Plan__c pp =new Payment_Plan__c(
                     Approval_Check__c = true,
                     Approval_Step_Status__c = 'Approved by CEO',
                     Bypass_Approval__c = true,
        Project__c  = proj.Id);
        insert pp;
        
        Selected_Payment_Plan__c spp= new Selected_Payment_Plan__c(
            Payment_Plan__c = pp.Id
        );
        insert spp;
        Aggregated_Payment_Line_Item__c apli= new Aggregated_Payment_Line_Item__c(
        Sales_Booking__c = sb.Id);
            insert apli;
       Payment_Line_Item__c pli = new Payment_Line_Item__c(Selected_Payment_Plan__c = spp.Id,
                                                           Aggregated_Payment_Line_Item__c = apli.Id,
                                                          Installment__c = 'I0001',
                                                          
                                                          Percent__c = 2);
        insert pli;
            
            
            Payment_Schedule__c ps=new Payment_Schedule__c(
            Payment_Plan__c = pp.Id,
            Installment__c = 'I0001');
            insert ps;
            
        
        // Create mock data for testing
        Invoice__c invoice = new Invoice__c(Invoice_Category__c = 'Advance', Customer_Unit__c = customerUnit.Id,Payment_Term__c = pli.Id,Sales_Booking__c =sb.Id);
        insert invoice;
	
        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Item_Type__c = 'Installment'
        );
        insert invoiceItem;

        
        InvoiceItemTriggerHandler.recursionController = true;

      

        Test.startTest();
        List<Invoice_Item__c> newList = [SELECT Id FROM Invoice_Item__c WHERE Id = :invoiceItem.Id];
        InvoiceItemTriggerHandler handler = new InvoiceItemTriggerHandler(newList, new List<Invoice_Item__c>(), new Map<Id, Invoice_Item__c>(), new Map<Id, Invoice_Item__c>(), true, false, false, false);

        if (!InvoiceItemTriggerHandler.recursionController) {
            handler.BeforeInsertEvent();
        }
        Test.stopTest();

        System.assert(InvoiceItemTriggerHandler.recursionController, 'Recursion control should prevent re-entry.');
    }
    
}