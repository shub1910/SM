public class FTCaseClosureBatch implements Database.Batchable<Id> {
    private Set<Id> caseIds;
    
    public FTCaseClosureBatch(Set<Id> caseIds) {
        this.caseIds = caseIds;
    }
    
    public Iterable<Id> start(Database.BatchableContext bc) {
        return new List<Id>(caseIds);
    }
    
    public void execute(Database.BatchableContext bc, List<Id> scope) {
        Set<Id> chunkIds = new Set<Id>(scope);
        // Process the FT Cases (typically scope is 1 to avoid SOQL limits inside)
        CaseTriggerHelper.processFTCaseClosureAsync(chunkIds);
    }
    
    public void finish(Database.BatchableContext bc) {
    }
}