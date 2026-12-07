public class LoopMessageSender {
    
    // Wrapper class to hold the input parameters
    public class LoopMessageInput {
        @InvocableVariable(required=true label='Customer Unit ID')
        public Id customerUnitId;
        
        @InvocableVariable(required=true label='Template ID')
        public String templateId;
        
        @InvocableVariable(required=true label='Deploy ID')
        public String deployId;
    }
    
    @InvocableMethod(label='Send Loop Message' description='Sends a Loop message with specified parameters')
    public static void sendLoopMessages(List<LoopMessageInput> inputs) {
        // Process each input in the list
        for(LoopMessageInput input : inputs) {
            sendLoopMessageFuture(
                input.customerUnitId,
                input.templateId,
                input.deployId
            );
        }
    }
    
    @future(callout=true)
    public static void sendLoopMessageFuture(
        Id customerUnitId,
        String templateId,
        String deployId
    ) {
        try {
            // Get current user's session ID
            //String sessionId = UserInfo.getSessionId();

            SFIntegration_User_Detail__mdt sfUserDetails = [Select Id, Label, Username__c, Password__c, DeveloperName from SFIntegration_User_Detail__mdt where DeveloperName = 'AdminLogin' LIMIT 1];
        string username = sfUserDetails.Username__c;
                    string password = sfUserDetails.Password__c;   
        string sessionId = CreateDrawloopDoc.getSessionId(username,password);
            
            // Initialize Loop Message
            Loop.loopMessage lm = new Loop.loopMessage();
            lm.sessionId = sessionId;
            
            // Add request with proper configuration
            lm.requests.add(new Loop.loopMessage.loopMessageRequest(
                customerUnitId,
                templateId,
                new Map<String, String> {
                    'deploy' => deployId
                }
            ));
            
            // Send the request
            lm.sendAllRequests();
        } catch(Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error sending Loop Message: ' + e.getMessage());
            throw new LoopMessageException('Failed to send Loop Message: ' + e.getMessage());
        }
    }
    
    // Custom exception class for better error handling
    public class LoopMessageException extends Exception {}
}