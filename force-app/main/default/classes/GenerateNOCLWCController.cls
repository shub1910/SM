/*
 * Name:  GenerateNOCLWCController.apxc
 * Author: Sujata.Moharana@dxfuturetech.com
 * Description: this is a controller class to call the drawloop method , which generated NOC documents.
 * Created Date:  Dec 2024
 * Last modified Date:
 * 
 * */

public class GenerateNOCLWCController {
    
    public static SFIntegration_User_Detail__mdt sfUserDetails = [Select Id, Label, Username__c, Password__c, DeveloperName from SFIntegration_User_Detail__mdt where DeveloperName = 'AdminLogin' LIMIT 1];
    
    @Future (callout=true)
    public static void getAgencyAndGenerateNOC(String agencyId){
        System.debug('agencyId ==> '+ agencyId);
        String username = sfUserDetails.Username__c;
        String password = sfUserDetails.Password__c;
        String PackageId = System.Label.Agency_PackageId;
        String PackageDeployId = System.Label.Agency_PackageDeployId;

        String result = 'error';
         try {
            if(agencyId != NULL) {
                Loop.loopMessage lm = new Loop.loopMessage();
                lm.sessionId = CreateDrawloopDoc.getSessionId(username, password);
                lm.requests.add(new Loop.loopMessage.loopMessageRequest( agencyId, PackageId, new Map<string, string> { 'deploy' => PackageDeployId } ));
                lm.sendAllRequests();
                //                 Dev Org :
                // package Id:a1cOt000006LqTBIA0
                // deployment ID:a1aOt000001G9A1IAK


                // Package id => a0pD700000BmoYKIAZ
                // PackageDeployId => Deployment ID- a0nD7000006Z8E6IAK  
            }            
            result = 'success';
       // } catch (Exception e) {
           // throw new AuraHandledException(e.getMessage());
            
             } catch (System.Exception e) {
          
            System.debug(LoggingLevel.ERROR, 'Exception occurred: ' + e.getMessage());
    
        }
    }
}