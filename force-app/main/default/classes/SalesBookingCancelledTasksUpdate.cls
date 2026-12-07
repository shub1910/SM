public class SalesBookingCancelledTasksUpdate {
    @InvocableMethod(label='Update Open Tasks' description='It updates the open tasks upon sales booking cancellation.')
    public static void updateTasksUponCancelling(List<Inputs> inputList) {
        try{
            List<Id> sbIds=new List<Id>();
            for(Inputs input : inputList) {
                Id sbId=input.salesBookingId;
                sbIds.add(sbId);
            }
            system.debug('sbIds: '+sbIds);
            String systemUser=Test.isRunningTest() ? UserInfo.getUserName() : System.Label.System_User;
            system.debug('systemUser: '+systemUser);
            User usr=[select id from user where Username=: systemUser limit 1];
            system.debug('user: '+usr);
            Map<Id, String> tskIdToOwner=new Map<Id, String>();
            List<Task> taskList=[select id,OwnerId,Prior_owner_Id__c,Cancelled__c from task where status='Open' and whatid in: sbIds];
            if(!taskList.isEmpty()){
                for(Task tsk:taskList){
                    tskIdToOwner.put(tsk.Id, tsk.ownerId);
                    tsk.ownerId=usr.Id;
                }
                update taskList;
                for(Task tsk: taskList){
                    tsk.status='Auto Rejected';
                    tsk.Prior_owner_Id__c=tskIdToOwner.get(tsk.Id);
                    tsk.Cancelled__c=true;
                }
                update taskList;
            }
            
        }catch(exception ex){
            system.debug('error line: '+ex.getLineNumber() + '    :  error: '+ex.getMessage());
        }
           
        
    }

    // Invocable method input structure
    public class Inputs {
        @InvocableVariable(label='Sales Booking Id' required=true)
        public Id salesBookingId;
    }
}