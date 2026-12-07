@IsTest
public class UpdateCustomerUnitKeysControllerTest {

    @testSetup
    static void setupData() {

        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;

        Sales_Booking__c sb = new Sales_Booking__c(
            Deal_Status__c = 'Active'
        );
        insert sb;

        String uniqueCUName = 'CU-' + DateTime.now().getTime();

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = uniqueCUName,
            Account__c = acc.Id,
            Sales_Booking__c = sb.Id,     
            Main_Door_Keys__c = 2,
            Access_Cards__c = 1,
            Owner_s_Manual__c = 'Provided',
            HandOver_Pack__c = 'Provided',
            Kitchen_Appliance_Warranty__c = 'Provided'
        );
        insert cu;

        Case cs = new Case(
            Status = 'New',
            Subject = 'Test Case',
            Existing_Customer_Unit__c = cu.Id
        );
        insert cs;
    }


    @IsTest
    static void testGetCustomerUnit() {

        Case cs = [
            SELECT Id
            FROM Case
            WHERE Existing_Customer_Unit__c != null
            LIMIT 1
        ];

        Test.startTest();
        Customer_Unit__c result =
            UpdateCustomerUnitKeysController.getCustomerUnit(cs.Id);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals('Provided', result.HandOver_Pack__c);
        System.assertEquals('Provided', result.Kitchen_Appliance_Warranty__c);
    }

    @IsTest
    static void testUpdateCustomerUnitAndCase() {

        Case cs = [
            SELECT Id, Existing_Customer_Unit__c
            FROM Case
            LIMIT 1
        ];

        Customer_Unit__c cu = [
            SELECT Id,
                   Main_Door_Keys__c,
                   Access_Cards__c,
                   Owner_s_Manual__c,
                   HandOver_Pack__c,
                   Kitchen_Appliance_Warranty__c
            FROM Customer_Unit__c
            WHERE Id = :cs.Existing_Customer_Unit__c
        ];

        cu.Main_Door_Keys__c = 3;
        cu.Access_Cards__c = 2;
        cu.Owner_s_Manual__c = 'Provided';
        cu.HandOver_Pack__c = 'Not Provided';
        cu.Kitchen_Appliance_Warranty__c = 'Not Provided';

        Test.startTest();
        UpdateCustomerUnitKeysController.updateCustomerUnitAndCase(cu, cs.Id);
        Test.stopTest();

        Case updatedCase = [
            SELECT Main_Door_Keys__c,
                   Access_Cards__c,
                   Owner_s_Manual__c,
                   HandOver_Pack__c,
                   Kitchen_Appliance_Warranty__c
            FROM Case
            WHERE Id = :cs.Id
        ];

        System.assertEquals(3, updatedCase.Main_Door_Keys__c);
        System.assertEquals(2, updatedCase.Access_Cards__c);
        System.assertEquals('Provided', updatedCase.Owner_s_Manual__c);
        System.assertEquals('Not Provided', updatedCase.HandOver_Pack__c);
        System.assertEquals('Not Provided', updatedCase.Kitchen_Appliance_Warranty__c);
    }

    @IsTest
    static void testGetCustomerUnit_NoLinkedCU() {

        Case cs = new Case(
            Status = 'New',
            Subject = 'Case Without CU'
        );
        insert cs;

        Test.startTest();
        Customer_Unit__c result =
            UpdateCustomerUnitKeysController.getCustomerUnit(cs.Id);
        Test.stopTest();

        System.assertEquals(null, result);
    }
}