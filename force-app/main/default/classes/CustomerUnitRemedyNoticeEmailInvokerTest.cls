@IsTest
public class CustomerUnitRemedyNoticeEmailInvokerTest {

    @TestSetup
    static void setupData() {

        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Remedy_Notice_Sent__c = false
        );
        insert cu;

        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Name = 'Test Buyer',
            Email__c = 'buyer@test.com'
        );
        insert buyer;

        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = cu.Id
        );
        insert tn;
    }

    @IsTest
    static void testNullRecordId() {

        String result =
            CustomerUnitRemedyNoticeEmailInvoker.invokeRemedyNoticeBatch(null);

        System.assertEquals(
            'Error: Record Id is missing.',
            result
        );
    }

    @IsTest
    static void testUnsupportedObject() {

        Case c = new Case(Subject = 'Test');
        insert c;

        String result =
            CustomerUnitRemedyNoticeEmailInvoker.invokeRemedyNoticeBatch(c.Id);

        System.assertEquals(
            'Error: Unsupported record type.',
            result
        );
    }

@IsTest
static void testBuyerMissingEmail() {

    Buyer__c b = [SELECT Id FROM Buyer__c LIMIT 1];
    b.Email__c = null;
    update b;

    Customer_Unit__c cu = [
        SELECT Id
        FROM Customer_Unit__c
        LIMIT 1
    ];

    String result =
        CustomerUnitRemedyNoticeEmailInvoker.invokeRemedyNoticeBatch(cu.Id);

    System.assertEquals(
        'Error: Email address is missing for some of the buyers.Please update and try again.',
        result
    );
}

    @IsTest
    static void testTerminationNoticeWithoutCustomerUnit() {

        Termination_Notices__c tn = new Termination_Notices__c();
        insert tn;

        String result =
            CustomerUnitRemedyNoticeEmailInvoker.invokeRemedyNoticeBatch(tn.Id);

        System.assertEquals(
            'Error: Termination Notice does not have a linked Customer Unit.',
            result
        );
    }

  @IsTest
static void testRemedyAlreadySent() {
    
    Buyer__c b = [SELECT Id FROM Buyer__c LIMIT 1];
    b.Email__c = 'buyer@test.com';
    update b;

    Customer_Unit__c cu = [
        SELECT Id, Remedy_Notice_Sent__c
        FROM Customer_Unit__c
        LIMIT 1
    ];
    cu.Remedy_Notice_Sent__c = true;
    update cu;

    String result =
        CustomerUnitRemedyNoticeEmailInvoker.invokeRemedyNoticeBatch(cu.Id);

    System.assertEquals(
        'Error:Remedy Notice has already been sent for this customer!!!!',
        result
    );
}
    
    @IsTest
static void testRemedyAlreadySentTer() {
    
    Buyer__c b = [SELECT Id FROM Buyer__c LIMIT 1];
    b.Email__c = 'buyer@test.com';
    update b;

    Termination_Notices__c cu = [
        SELECT Id
        FROM Termination_Notices__c
        LIMIT 1
    ];
    

    String result =
        CustomerUnitRemedyNoticeEmailInvoker.invokeRemedyNoticeBatch(cu.Id);

    
}

  
  @IsTest
static void testNoPdfFound() {

    // Buyer email valid
    Buyer__c b = [SELECT Id FROM Buyer__c LIMIT 1];
    b.Email__c = 'buyer@test.com';
    update b;

    Customer_Unit__c cu = [
        SELECT Id, Remedy_Notice_Sent__c
        FROM Customer_Unit__c
        LIMIT 1
    ];
    cu.Remedy_Notice_Sent__c = false;
    update cu;

    String result =
        CustomerUnitRemedyNoticeEmailInvoker.invokeRemedyNoticeBatch(cu.Id);

    System.assertEquals(
        'Error: No Remedy Notice PDF found for this record.',
        result
    );
}

}