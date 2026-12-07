@isTest
public class FieldTrackingHandlerTest {

    @testSetup
    static void setupData() {
        List<Field_Tracking_Config__c> configs = new List<Field_Tracking_Config__c>{
            new Field_Tracking_Config__c(Object_API__c='Inventory__c', Field_API__c='Inventory_Status__c', Is_Active__c=true),
            new Field_Tracking_Config__c(Object_API__c='Sales_Booking__c', Field_API__c='Deal_Status__c', Is_Active__c=true),
            new Field_Tracking_Config__c(Object_API__c='Account', Field_API__c='Authorization_Type__c', Is_Active__c=true),
            new Field_Tracking_Config__c(Object_API__c='Customer_Unit__c', Field_API__c='Appointment_Status__c', Is_Active__c=true),
            new Field_Tracking_Config__c(Object_API__c='Lead', Field_API__c='Budget__c', Is_Active__c=true),
            new Field_Tracking_Config__c(Object_API__c='Agency__c', Field_API__c='City_of_Registration__c', Is_Active__c=true),
            new Field_Tracking_Config__c(Object_API__c='Buyer__c', Field_API__c='Comment__c', Is_Active__c=true),
            new Field_Tracking_Config__c(Object_API__c='EOI__c', Field_API__c='Additional_Comments__c', Is_Active__c=true),
            new Field_Tracking_Config__c(Object_API__c='Calling_List__c', Field_API__c='Type__c', Is_Active__c=true),
            new Field_Tracking_Config__c(Object_API__c='Deal_Exception_Request__c', Field_API__c='List_of_Units__c', Is_Active__c=true),
            new Field_Tracking_Config__c(Object_API__c='DER_Units__c', Field_API__c='Commission_Amount_DB__c', Is_Active__c=true)
        };
        insert configs;
    }

    @isTest
    static void testInventoryChange() {
        Inventory__c inv = new Inventory__c(Inventory_Status__c='Available');
        insert inv;

        Inventory__c oldInv = inv.clone(false, true);
        oldInv.Inventory_Status__c = 'Available';

        inv.Inventory_Status__c = 'Reserved';
        update inv;

        List<SObject> newList = [SELECT Id, Inventory_Status__c FROM Inventory__c WHERE Id = :inv.Id];
        Map<Id, SObject> oldMap = new Map<Id, SObject>{ inv.Id => oldInv };

        Test.startTest();
        FieldTrackingHandler.logChanges(newList, oldMap);
        Test.stopTest();
    }

    @isTest
    static void testSalesBookingChange() {
        Sales_Booking__c sb = new Sales_Booking__c(Deal_Status__c='Transferred');
        insert sb;

        Sales_Booking__c oldSb = sb.clone(false, true);
        oldSb.Deal_Status__c = 'Transferred';

        sb.Deal_Status__c = 'Restricted';
        update sb;

        List<SObject> newList = [SELECT Id, Deal_Status__c FROM Sales_Booking__c WHERE Id = :sb.Id];
        Map<Id, SObject> oldMap = new Map<Id, SObject>{ sb.Id => oldSb };

        Test.startTest();
        FieldTrackingHandler.logChanges(newList, oldMap);
        Test.stopTest();
    }

    @isTest
    static void testNullOldMap() {
        Inventory__c inv = new Inventory__c(Inventory_Status__c='Available');
        insert inv;

        List<SObject> newList = [SELECT Id, Inventory_Status__c FROM Inventory__c WHERE Id = :inv.Id];

        Test.startTest();
        FieldTrackingHandler.logChanges(newList, null);
        Test.stopTest();
    }

    @isTest
    static void testAccountChange() {
        Account acc = new Account(Name='Test Account', Authorization_Type__c='Owner');
        insert acc;

        Account oldAcc = acc.clone(false, true);
        oldAcc.Authorization_Type__c = 'Owner';

        acc.Authorization_Type__c = 'Others';
        update acc;

        List<SObject> newList = [SELECT Id, Authorization_Type__c FROM Account WHERE Id = :acc.Id];
        Map<Id, SObject> oldMap = new Map<Id, SObject>{ acc.Id => oldAcc };

        Test.startTest();
        FieldTrackingHandler.logChanges(newList, oldMap);
        Test.stopTest();
    }

    @isTest
    static void testLogChangesLead() {
        Lead leadRec = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Company = 'Test Company',
            Budget__c = 'Between 1 Mn to 1.5 Mn',
            MobilePhone = '9876543210',
            Email = 'testlead@example.com'
        );
        insert leadRec;

        Lead oldLead = leadRec.clone(false, true, false, false);
        oldLead.Budget__c = 'Between 1 Mn to 1.5 Mn';

        leadRec.Budget__c = 'Between 2 Mn to 2.5 Mn';
        update leadRec;

        List<SObject> newList = [SELECT Id, Budget__c FROM Lead WHERE Id = :leadRec.Id];
        Map<Id, SObject> oldMap = new Map<Id, SObject>{ leadRec.Id => oldLead };

        Test.startTest();
        FieldTrackingHandler.logChanges(newList, oldMap);
        Test.stopTest();
    }

    @isTest
    static void testLogChangesCase() {
        Sales_Booking__c salesbooking = new Sales_Booking__c(Deal_Status__c='Transferred');
        insert salesbooking;

        Customer_Unit__c cus = new Customer_Unit__c(
            Access_Cards__c = 5,
            Sales_Booking__c = salesbooking.Id,
            Appointment_Status__c = 'Requested'
        );
        insert cus;

        Case caseRec = new Case(
            Subject = 'Test Case',
            Status = 'New',
            Origin = 'Phone',
            Existing_Customer_Unit__c = cus.Id
        );
        insert caseRec;

        Case oldCase = caseRec.clone(false, true, false, false);
        oldCase.Status = 'New';

        caseRec.Status = 'Closed';
        update caseRec;

        List<SObject> newList = [SELECT Id, Status FROM Case WHERE Id = :caseRec.Id];
        Map<Id, SObject> oldMap = new Map<Id, SObject>{ caseRec.Id => oldCase };

        Test.startTest();
        FieldTrackingHandler.logChanges(newList, oldMap);
        Test.stopTest();
    }
     @isTest
  static void testLogChangesForDERAndDERUnits() {
    Deal_Exception_Request__c der = new Deal_Exception_Request__c(
      List_of_Units__c = 'Unit A'
    );
    insert der;
    Deal_Exception_Request__c oldDer = der.clone(false, true, false, false);
    oldDer.List_of_Units__c = 'Unit A';
    der.List_of_Units__c = 'Unit B';
    update der;
    DER_Units__c derUnit = new DER_Units__c(
      Commission_Amount_DB__c = 100,
      Deal_Exception_Request__c = der.Id
    );
    insert derUnit;
    DER_Units__c oldDerUnit = derUnit.clone(false, true, false, false);
    oldDerUnit.Commission_Amount_DB__c = 100;
    derUnit.Commission_Amount_DB__c = 150;
    update derUnit;
    List<SObject> newList = new List<SObject>{
      [
        SELECT Id, List_of_Units__c
        FROM Deal_Exception_Request__c
        WHERE Id = :der.Id
      ],
      [
        SELECT Id, Commission_Amount_DB__c
        FROM DER_Units__c
        WHERE Id = :derUnit.Id
      ]
    };
    Map<Id, SObject> oldMap = new Map<Id, SObject>{
      der.Id => oldDer,
      derUnit.Id => oldDerUnit
    };
    Test.startTest();
    try {
      FieldTrackingHandler.logChanges(newList, oldMap);
    } catch (Exception e) {
    }
    Test.stopTest();
  }
  @isTest
  static void testLogChangescallinglist() {
    Calling_List__c callist = new Calling_List__c(Type__c = ' DP');
    insert callist;
    Calling_List__c oldcal = callist.clone(false, true, false, false);
    callist.Type__c = 'DP';
    callist.Type__c = 'Installment';
    try {
      update callist;
    } catch (Exception e) {
    }
    List<SObject> newList = [
      SELECT Id, Type__c
      FROM Calling_List__c
      WHERE Id = :callist.Id
    ];
    Map<Id, SObject> oldMap = new Map<Id, SObject>{ callist.Id => oldcal };
    Test.startTest();
    FieldTrackingHandler.logChanges(newList, oldMap);
    Test.stopTest();
  }
  @isTest
  static void testLogChangesEoi() {
    EOI__c Eoi = new EOI__c(Additional_Comments__c = ' DP');
    insert Eoi;
    EOI__c oldeoi = Eoi.clone(false, true, false, false);
    Eoi.Additional_Comments__c = 'DP';
    Eoi.Additional_Comments__c = 'Installment';
    try {
      update Eoi;
    } catch (Exception e) {
    }
    List<SObject> newList = [
      SELECT Id, Additional_Comments__c
      FROM EOI__c
      WHERE Id = :Eoi.Id
    ];
    Map<Id, SObject> oldMap = new Map<Id, SObject>{ Eoi.Id => oldeoi };
    Test.startTest();
    FieldTrackingHandler.logChanges(newList, oldMap);
    Test.stopTest();
  }
  @isTest
  static void testLogChangebuy() {
    Buyer__c buy = new Buyer__c(Comment__c = 'Buytest');
    insert buy;
    Buyer__c oldbuy = buy.clone(false, true, false, false);
    buy.Comment__c = 'Buytest';
    buy.Comment__c = 'Installment';
    try {
      update buy;
    } catch (Exception e) {
    }
    List<SObject> newList = [
      SELECT Id, Comment__c
      FROM Buyer__c
      WHERE Id = :buy.Id
    ];
    Map<Id, SObject> oldMap = new Map<Id, SObject>{ buy.Id => oldbuy };
    Test.startTest();
    FieldTrackingHandler.logChanges(newList, oldMap);
    Test.stopTest();
  }
  @isTest
  static void testLogChangeagency() {
    Agency__c agency = new Agency__c(City_of_Registration__c = 'Delhi');
    insert agency;
    Agency__c oldagency = agency.clone(false, true, false, false);
    agency.City_of_Registration__c = 'Delhi';
    agency.City_of_Registration__c = 'Mumbai';
    try {
      update agency;
    } catch (Exception e) {
    }
    List<SObject> newList = [
      SELECT Id, City_of_Registration__c
      FROM Agency__c
      WHERE Id = :agency.Id
    ];
    Map<Id, SObject> oldMap = new Map<Id, SObject>{ agency.Id => oldagency };
    Test.startTest();
    FieldTrackingHandler.logChanges(newList, oldMap);
    Test.stopTest();
  }
}