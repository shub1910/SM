public class DateTimeUtility {
    /**
     * Invocable method to add days, hours, or minutes to a datetime
     * Can be used in Lightning Flow
     * 
     * @param request List of input parameters
     * @return List of resulting datetimes
     */
    @InvocableMethod(
        label='Add Time to Datetime' 
        description='Adds specified days, hours, or minutes to a datetime'
    )
    public static List<Datetime> addTimeToDateTime(List<DateTimeRequest> request) {
        List<Datetime> results = new List<Datetime>();
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours'];
        for (DateTimeRequest req : request) {
            // Start with the base datetime (or current datetime if not provided)
            Datetime baseDateTime = req.baseDateTime != null 
                ? req.baseDateTime 
                : System.now();
            
            // Add days if specified
            if (req.daysToAdd != null) {
                DateTime endDate = system.now().addDays(req.daysToAdd);
                Long businessMilliseconds = BusinessHours.diff(bh.Id, system.now(), endDate);
                baseDateTime = BusinessHours.add(bh.Id, system.now(), businessMilliseconds); 
                //baseDateTime = baseDateTime.addDays(req.daysToAdd );
            }
            
            // Add hours if specified
            if (req.hoursToAdd != null) {
                baseDateTime = BusinessHours.add(bh.Id, system.now(), req.hoursToAdd*60*60*1000); 
                //baseDateTime = baseDateTime.addHours(req.hoursToAdd);
            }
            
            // Add minutes if specified
            if (req.minutesToAdd != null) {
                baseDateTime = BusinessHours.add(bh.Id, system.now(), req.minutesToAdd*60*1000); 
                //baseDateTime = baseDateTime.addMinutes(req.minutesToAdd);
            }
            
            results.add(baseDateTime);
        }
        
        return results;
    }
    
    /**
     * Inner class to define the input parameters for the invocable method
     */
    public class DateTimeRequest {
        @InvocableVariable(
            label='Base DateTime' 
            description='Optional. If not provided, current datetime will be used.'
            required=false
        )
        public Datetime baseDateTime;
        
        @InvocableVariable(
            label='Days to Add' 
            description='Optional number of days to add'
            required=false
        )
        public Integer daysToAdd;
        
        @InvocableVariable(
            label='Hours to Add' 
            description='Optional number of hours to add'
            required=false
        )
        public Integer hoursToAdd;
        
        @InvocableVariable(
            label='Minutes to Add' 
            description='Optional number of minutes to add'
            required=false
        )
        public Integer minutesToAdd;
    }
}