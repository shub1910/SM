public class LeadRecordController {
    
    @auraenabled(cacheable=true)
    public static lead getLead(string recordId){
        return [SELECT Id,Status FROM Lead WHERE Id = : recordId];
    }

}