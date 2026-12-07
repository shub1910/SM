public with sharing class UserOrQueueUtility {
    /**
     * Invocable method to fetch User ID or Queue Group ID based on input.
     * 
     * @param request List of input parameters.
     * @return List of User ID or Queue Group ID based on input.
     */
    @InvocableMethod(
        label='Get User or Queue ID' 
        description='Fetches User ID or Queue Group ID based on username or queue name.'
    )
    public static List<Id> getUserOrQueueId(List<Request> request) {
        List<Id> results = new List<Id>();
        
        for (Request req : request) {
            Id resultId = null;

            // Check for username and query the User object
            if (String.isNotBlank(req.username)) {
                User userRecord = [
                    SELECT Id 
                    FROM User 
                    WHERE Username = :req.username 
                    LIMIT 1
                ];
                resultId = userRecord.Id;
            } 
            // If no username is provided or user not found, check for queue name
            else if (String.isNotBlank(req.queueName)) {
                Group queueRecord = [
                    SELECT Id 
                    FROM Group 
                    WHERE Type = 'Queue' AND DeveloperName = :req.queueName 
                    LIMIT 1
                ];
                resultId = queueRecord.Id;
            }
          

            results.add(resultId);
        }
        
        return results;
    }

    /**
     * Inner class to define the input parameters for the invocable method
     */
    public class Request {
        @InvocableVariable(
            label='Username' 
            description='Salesforce username to fetch the User ID.' 
            required=false
        )
        public String username;

        @InvocableVariable(
            label='Queue Name' 
            description='Queue name to fetch the Queue Group ID.' 
            required=false
        )
        public String queueName;
    }
}