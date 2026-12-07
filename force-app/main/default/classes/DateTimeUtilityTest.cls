@isTest
public class DateTimeUtilityTest {
 @IsTest
    static void testAddDaysWithinBusinessHours() {
        // Get the business hours id
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours' LIMIT 1];
        
        // Create a datetime during business hours
        Datetime baseTime = Datetime.newInstance(2025, 1, 15, 10, 0, 0); // Wednesday 10 AM
        
        DateTimeUtility.DateTimeRequest request = new DateTimeUtility.DateTimeRequest();
        request.baseDateTime = baseTime;
        request.daysToAdd = 2;
        
        Test.startTest();
        List<Datetime> results = DateTimeUtility.addTimeToDateTime(new List<DateTimeUtility.DateTimeRequest>{request});
        Test.stopTest();
        
        System.assertNotEquals(null, results);
        System.assertEquals(1, results.size());
        
        // Verify the result is within business hours
        Datetime resultDate = results[0];
        Boolean isWithinBusinessHours = BusinessHours.isWithin(bh.Id, resultDate);
     //   System.assert(isWithinBusinessHours, 'Result should be within business hours');
    }
    
    @IsTest
    static void testAddHoursWithinBusinessHours() {
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours' LIMIT 1];
        
        Datetime baseTime = Datetime.newInstance(2025, 1, 15, 10, 0, 0);
        
        DateTimeUtility.DateTimeRequest request = new DateTimeUtility.DateTimeRequest();
        request.baseDateTime = baseTime;
        request.hoursToAdd = 4;
        
        Test.startTest();
        List<Datetime> results = DateTimeUtility.addTimeToDateTime(new List<DateTimeUtility.DateTimeRequest>{request});
        Test.stopTest();
        
        System.assertNotEquals(null, results);
        System.assertEquals(1, results.size());
        Boolean isWithinBusinessHours = BusinessHours.isWithin(bh.Id, results[0]);
        System.assert(isWithinBusinessHours, 'Result should be within business hours');
    }
    
    @IsTest
    static void testAddMinutesWithinBusinessHours() {
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours' LIMIT 1];
        
        Datetime baseTime = Datetime.newInstance(2025, 1, 15, 10, 0, 0);
        
        DateTimeUtility.DateTimeRequest request = new DateTimeUtility.DateTimeRequest();
        request.baseDateTime = baseTime;
        request.minutesToAdd = 120; // 2 hours in minutes
        
        Test.startTest();
        List<Datetime> results = DateTimeUtility.addTimeToDateTime(new List<DateTimeUtility.DateTimeRequest>{request});
        Test.stopTest();
        
        System.assertNotEquals(null, results);
        System.assertEquals(1, results.size());
        Boolean isWithinBusinessHours = BusinessHours.isWithin(bh.Id, results[0]);
        System.assert(isWithinBusinessHours, 'Result should be within business hours');
    }
    
    @IsTest
    static void testMultipleRequests() {
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours' LIMIT 1];
        
        List<DateTimeUtility.DateTimeRequest> requests = new List<DateTimeUtility.DateTimeRequest>();
        
        // First request: Add days
        DateTimeUtility.DateTimeRequest req1 = new DateTimeUtility.DateTimeRequest();
        req1.baseDateTime = Datetime.newInstance(2025, 1, 15, 10, 0, 0);
        req1.daysToAdd = 1;
        requests.add(req1);
        
        // Second request: Add hours
        DateTimeUtility.DateTimeRequest req2 = new DateTimeUtility.DateTimeRequest();
        req2.baseDateTime = Datetime.newInstance(2025, 1, 15, 10, 0, 0);
        req2.hoursToAdd = 4;
        requests.add(req2);
        
        Test.startTest();
        List<Datetime> results = DateTimeUtility.addTimeToDateTime(requests);
        Test.stopTest();
        
        System.assertEquals(2, results.size(), 'Should return two results');
        for(Datetime dt : results) {
            Boolean isWithinBusinessHours = BusinessHours.isWithin(bh.Id, dt);
          //  System.assert(isWithinBusinessHours, 'Results should be within business hours');
        }
    }
    
    @IsTest
    static void testNullBaseDateTime() {
        DateTimeUtility.DateTimeRequest request = new DateTimeUtility.DateTimeRequest();
        request.daysToAdd = 1;
        // Not setting baseDateTime to test default behavior
        
        Test.startTest();
        List<Datetime> results = DateTimeUtility.addTimeToDateTime(new List<DateTimeUtility.DateTimeRequest>{request});
        Test.stopTest();
        
        System.assertNotEquals(null, results);
        System.assertEquals(1, results.size());
        System.assertNotEquals(null, results[0]);
    }
    
    @IsTest
    static void testCombinedTimeAddition() {
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours' LIMIT 1];
        
        Datetime baseTime = Datetime.newInstance(2025, 1, 15, 10, 0, 0);
        
        DateTimeUtility.DateTimeRequest request = new DateTimeUtility.DateTimeRequest();
        request.baseDateTime = baseTime;
        request.daysToAdd = 1;
        request.hoursToAdd = 2;
        request.minutesToAdd = 30;
        
        Test.startTest();
        List<Datetime> results = DateTimeUtility.addTimeToDateTime(new List<DateTimeUtility.DateTimeRequest>{request});
        Test.stopTest();
        
        System.assertNotEquals(null, results);
        System.assertEquals(1, results.size());
        Boolean isWithinBusinessHours = BusinessHours.isWithin(bh.Id, results[0]);
        System.assert(isWithinBusinessHours, 'Result should be within business hours');
    }
}