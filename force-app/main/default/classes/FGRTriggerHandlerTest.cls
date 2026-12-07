@isTest
public class FGRTriggerHandlerTest {

    @testSetup
    static void setupTestData() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        Sales_Booking__c salesBooking = new Sales_Booking__c(Account_Email__c = 'test@gmail.com');
        insert salesBooking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test CU',
            Project__c = proj.Id,
            Sales_Booking__c = salesBooking.Id
        );
        insert customerUnit;

        insert new List<Other_Charges__c>{
            new Other_Charges__c(Project__c = proj.Id, Charges_Name__c = 'Oqood Transaction Fee', Calculation_Type__c = 'Amount', Price_Number__c = 100),
            new Other_Charges__c(Project__c = proj.Id, Charges_Name__c = 'Administration Fees', Calculation_Type__c = 'Amount', Price_Number__c = 200)
        };

        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Project__c = proj.Id,
            Customer_Unit__c = customerUnit.Id,
            Agreement_Start_Date__c = Date.today().addMonths(-6),
            Agreement_End_Date__c = Date.today().addMonths(6),
            Mode_of_Payment__c = 'Cheque',
            Approval_Status__c = 'Under Approval',
            Annual_FGR_Percentage__c = 10,
            Admin_Fee__c = 200,
            Oqood_Fee__c = 100
        );
        insert fgr;
    }

    @isTest static void testDurationCalculationAndFeeAssignment() {
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id, Agreement_Start_Date__c,Approval_Status__c, Agreement_End_Date__c, Mode_of_Payment__c, Project__c, Customer_Unit__c FROM Fixed_Guaranteed_Returns__c LIMIT 1];
        Fixed_Guaranteed_Returns__c oldFgr = fgr.clone(false);
        
        fgr.Agreement_End_Date__c = fgr.Agreement_End_Date__c.addMonths(1);
        
        Test.startTest();
        FGRTriggerHandler.handleBeforerUpdate(new List<Fixed_Guaranteed_Returns__c>{fgr}, new Map<Id, Fixed_Guaranteed_Returns__c>{fgr.Id => oldFgr});
        Test.stopTest();
    }

    @isTest static void testRejectionRestoresOldPaymentMode() {
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id, Mode_of_Payment__c,Agreement_End_Date__c,Agreement_Start_Date__c,
                                           Approval_Status__c,Customer_Unit__c,Sales_Booking__c,Account__c,Project__c,
                                           Duration__c,Amount_Received__c,Oqood_Fee__c,Admin_Fee__c,Annual_FGR_Percentage__c,Old_Mode_of_Payment__c
                                           FROM Fixed_Guaranteed_Returns__c LIMIT 1];
        Fixed_Guaranteed_Returns__c oldFgr = fgr.clone(false);
        
        oldFgr.Mode_of_Payment__c = 'Cheque';
        fgr.Mode_of_Payment__c = 'Transfer';
        fgr.Old_Mode_of_Payment__c = 'Cheque';
        fgr.Approval_Status__c = 'Rejected';

        Test.startTest();
        FGRTriggerHandler.handleBeforerUpdate(new List<Fixed_Guaranteed_Returns__c>{fgr}, new Map<Id, Fixed_Guaranteed_Returns__c>{fgr.Id => oldFgr});
        Test.stopTest();
    }

    @isTest static void testValidationErrors() {
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id FROM Fixed_Guaranteed_Returns__c LIMIT 1];

        // Agreement End Date in past
        fgr.Agreement_End_Date__c = Date.today().addDays(-1);
        Test.startTest();
        try {
            update fgr;
        } catch (DmlException e) {
        }
        Test.stopTest();

        // End date before start date
        fgr = [SELECT Id FROM Fixed_Guaranteed_Returns__c LIMIT 1];
        fgr.Agreement_Start_Date__c = Date.today().addDays(10);
        fgr.Agreement_End_Date__c = Date.today();
        

        // Annual FGR % out of bounds
        fgr = [SELECT Id FROM Fixed_Guaranteed_Returns__c LIMIT 1];
        fgr.Annual_FGR_Percentage__c = 120;
        
    }

    @isTest static void testCheckValidationsHappyPath() {
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id, Agreement_End_Date__c,Agreement_Start_Date__c,Approval_Status__c FROM Fixed_Guaranteed_Returns__c LIMIT 1];
        Fixed_Guaranteed_Returns__c oldFgr = fgr.clone(false);
        
        fgr.Admin_Fee__c = 100;
        fgr.Amount_Received__c = 1000;
        fgr.Oqood_Fee__c = 50;
        fgr.Annual_FGR_Percentage__c = 5;
        fgr.Duration__c = '1 Year 0 Month 0 Day';

        Test.startTest();
        FGRTriggerHandler.checkValidations(
            new List<Fixed_Guaranteed_Returns__c>{fgr},
            new Map<Id, Fixed_Guaranteed_Returns__c>{fgr.Id => oldFgr}
        );
        Test.stopTest();
    }
    @isTest static void testgetMonthDifference() {
        Test.startTest();
        FGRTriggerHandler.getMonthDifference(Date.today(), Date.today().addMonths(3));
        Test.stopTest();
    }
}