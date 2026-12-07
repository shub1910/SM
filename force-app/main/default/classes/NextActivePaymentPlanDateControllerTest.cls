@isTest
public with sharing class NextActivePaymentPlanDateControllerTest {
    
    @IsTest
    public static void mainTest(){
        Date today = Date.today();
        
        System.Test.startTest();
            Date nextActiveDate = NextActivePaymentPlanDateController.getNextPaymentDate(null);
        System.Test.stopTest();

        System.Assert.areEqual(nextActiveDate, today);

    }
}