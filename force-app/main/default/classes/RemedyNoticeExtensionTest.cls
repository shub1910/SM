@isTest
public class RemedyNoticeExtensionTest {

    private static Map<String, Id> createBaseData() {

        Operating_Units__c ou = new Operating_Units__c(
            Name = 'Test OU',
            Legal_Entity_Name__c = 'Test Entity'
        );
        insert ou;

        Project__c proj = new Project__c(
            Name = 'Test Project',
            Operating_Unit__c = ou.Id
        );
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = proj.Id
        );
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Unit 101',
            Sales_Booking__c = sb.Id,
            Project__c = proj.Id,
            Outstanding_Admin_Fees__c = 50,
            Outstanding_Oqood_Fees__c = 30,
            Outstanding_Other_Charges__c = 20,
            Outstanding_Furniture_Charges__c = 10,
            Total_Penalty_Amount__c = 10
        );
        insert cu;

        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = sb.Id
        );
        insert buyer;

        Receipt__c rec = new Receipt__c(
            Customer_Unit__c = cu.Id,
            Oracle_Receipt_Status__c = 'CLEARED',
            Receipt_Date__c = Date.today()
        );
        insert rec;

        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = cu.Id,
            Invoice_Due_Date__c = Date.today().addDays(-10)
        );
        insert inv;

        return new Map<String, Id>{
            'ou' => ou.Id,
            'proj' => proj.Id,
            'sb' => sb.Id,
            'cu' => cu.Id,
            'buyer' => buyer.Id,
            'rec' => rec.Id,
            'inv' => inv.Id
        };
    }

    @isTest
    static void testStandardControllerCustomerUnit() {

        Map<String, Id> data = createBaseData();
        Customer_Unit__c cu =
            [SELECT Id FROM Customer_Unit__c WHERE Id = :data.get('cu')];

        Test.startTest();
        ApexPages.StandardController sc =
            new ApexPages.StandardController(cu);
        RemedyNoticeExtension ext =
            new RemedyNoticeExtension(sc);

        Boolean result =
            RemedyNoticeExtension.generateDocument(cu.Id);
        Test.stopTest();

        System.assertEquals(true, result);
    }

    @isTest
    static void testTerminationNoticePath() {

        Map<String, Id> data = createBaseData();

        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = data.get('cu')
        );
        insert tn;

        Test.startTest();
        ApexPages.StandardController sc =
            new ApexPages.StandardController(tn);
        RemedyNoticeExtension ext =
            new RemedyNoticeExtension(sc);
        Test.stopTest();

        System.assertNotEquals(null, ext.customerUnit);
    }

    @isTest
    static void testInjectedConstructor() {

        Map<String, Id> data = createBaseData();

        RemedyNoticeExtension ext = new RemedyNoticeExtension(
            [SELECT Id FROM Customer_Unit__c WHERE Id = :data.get('cu')],
            new List<Buyer__c>{
                [SELECT Id FROM Buyer__c WHERE Id = :data.get('buyer')]
            },
            [SELECT Id FROM Operating_Units__c WHERE Id = :data.get('ou')],
            [SELECT Id FROM Receipt__c WHERE Id = :data.get('rec')],
            [SELECT Id FROM Invoice__c WHERE Id = :data.get('inv')],
            12000
        );

        System.assertEquals(12000, ext.balPay);
    }


    @isTest
    static void testGetVfPageName() {

        Map<String, Id> data = createBaseData();

        String pageName =
            RemedyNoticeExtension.getVfPageName(
                (String)data.get('cu')
            );

        System.assertEquals(
            'RemedyNoticeCategoryB',
            pageName
        );
    }
}