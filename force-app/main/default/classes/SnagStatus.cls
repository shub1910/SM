@RestResource(urlMapping='/UnitInspection/*')//*****Aditya: 15/Feb/24 created for receiving snags**********//
global  class SnagStatus{
    public static Boolean bUUpdateflag = false;
    public static List<Customer_Unit__c> bookingUnitList;
    public static list<string> lstHandoverCaseRecTypes = new list<string>{
        'Handover'
    };

    @HttpPost
    global static void CaptureSnagStatus( String OnsiteHODate,String ViewingStat,String RevCompDate,String ThirdViewDate, 
                                          String UnitName, String SnagStat, String SnagCompletionTargetDate, 
                                          Integer TotalSnags, Integer OpenSnags, 
                                          Integer ClosedSnags,String VerifiedSnags,String FirstViewingDate,
                                          String SecondViewingDate,String ThirdViewingDate,String HE1,String HE2,String HE3, String Remarks, 
                                          String ResubTrgetDate,String ActlCompDate, String RRFId) 
                                          {

       ResponseWrapper objResponseWrapper = new ResponseWrapper();
        Set<Id> recTypeIdSet=new Set<Id>();
        date dFirstViewDate;
        for(RecordType rec :[SELECT DeveloperName,Id,Name
                 FROM RecordType
                 WHERE SobjectType = 'Case'
                 And DeveloperName IN : lstHandoverCaseRecTypes ])
                 {
                  recTypeIdSet.add(rec.Id);//where Unit_Active__c='Yes'
                 }
                 //system.debug('aditya is here'+UnitName);
      //UnitName='OM_AIDAA_B0001_U14';
      System.debug('thedebug: UnitName: '+UnitName);
        List<Customer_Unit__c> SngBUList= [Select Id,Account__c,Snag_Received__c,Snags_Completed__c,Name,Snag_Status__c,
        Revised_Snag_Completion_Date__c,Handover_Executive_1__c,Handover_Executive_2__c
        ,Total_Snags__c,Total_Snags_Open__c,Actual_Snag_Completion_Date__c,Snag_Completion_Date__c,Total_Snags_Closed__c,Project_Name__c,First_Viewing_Date__c,Second_Viewing_Date__c
         from Customer_Unit__c where Name=:UnitName limit 1];
         //system.debug('unit'+UnitName +SngBUList);
        if(SngBUList == NULL || SngBUList.isEmpty()){              
            objResponseWrapper.status = 'No Unit found, please enter correct unit and try again !!';
            objResponseWrapper.statusCode = '400';
            RestContext.response.responseBody = Blob.valueOf(JSON.serialize(objResponseWrapper));
        }
           if(!SngBUList.isEmpty()){
               
                List<Case> TaskLst= new List<Case>();
                List<Customer_Unit__c> lstBu = new  List<Customer_Unit__c>();
          
               if(String.isNotBlank(SnagStat)) {
                        
                            Customer_Unit__c objBu = new Customer_Unit__c();
                            objBu.Id = SngBUList[0].Id;
                            objBu.Total_Snags_Closed__c= ClosedSnags;                            
                            objBu.Total_Snags__c= TotalSnags;                           
                            objBu.Total_Snags_Open__c=OpenSnags;
                           // if(RRFId!=''){objBu.RRF_Id__c = RRFId;}                           
                            
                            if(SnagStat=='Open')                              
                            {
                              objBu.Snag_Received__c=True;
                            }
                            else if(SnagStat=='Offered for Inspection' || SnagStat=='Verified-Ready for Handover'||SnagStat=='Closed')
                            {
                              objBu.Snags_Completed__c= True;                               
                            }
                            if(SnagStat!='')
                            {
                            objBu.Snag_Status__c=SnagStat;
                                if(HE1!=''){
                                    objBu.Handover_Executive_1__c=HE1;
                                   }
                                if(HE2!=''){
                                    objBu.Handover_Executive_2__c=HE2;
                                    }
                            }                                                     
                            if(Remarks !=''){
                                objBu.Snag_Remarks__c= Remarks;
                            }
                            if(String.isNotBlank(RevCompDate))
                            {
                              objBu.Revised_Snag_Completion_Date__c=date.valueOf(RevCompDate);
                            }
                            if( String.isNotBlank( FirstViewingDate) ) 
                               {
                                  objBu.First_Viewing_Date__c=date.valueOf(FirstViewingDate);
                               }
                            if( String.isNotBlank( SecondViewingDate) ) {
                                  objBu.Second_Viewing_Date__c=date.valueOf(SecondViewingDate);
                                }
                            if( String.isNotBlank( ThirdViewDate) ) {
                                  objBu.Third_Unit_Viewing_Date__c=date.valueOf(ThirdViewDate);
                                }  
                                
                            if(String.isNotBlank(SnagCompletionTargetDate))
                            {
                                objBu.Snag_Completion_Date__c=date.valueOf(SnagCompletionTargetDate);
                            }   
                            if(String.isNotBlank( ActlCompDate) ) {
                                objBu.Actual_Snag_Completion_Date__c=date.valueOf(ActlCompDate);
                            }
                       lstBu.add(objBu);   
                }              
               
             
                if(lstBu.size() > 0) {
                    bookingUnitList = lstbu;                    
                    if(SnagStat=='Open'|| SnagStat=='Offered for Inspection' || SnagStat=='Verified-Ready for Handover'||SnagStat=='Closed'){
                        bUUpdateflag = true;//SendSRFToCustomer.fetchSRFDocfromOnsiteAPI(SngBUList, SnagStat,dFirstViewDate);
                    }
                    if(bUUpdateflag == true) {
                        update lstbu;                                       
                     try{
                        objResponseWrapper.status = 'Snag Details Updated Successfully';
                        objResponseWrapper.statusCode = '200';
                        System.debug('objResponseWrapper:::' +objResponseWrapper);
                        System.debug(JSON.serialize(objResponseWrapper));
                        String str = JSON.serialize(objResponseWrapper);
                        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(objResponseWrapper));
                        Restcontext.response.statusCode = 200;
                       }
                       catch( Exception ex ) {
                        system.debug( ex.getMessage() );
                        objResponseWrapper.errorMessage = ex.getMessage();
                        objResponseWrapper.statusCode = '400';
                        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(objResponseWrapper));
                        Restcontext.response.statusCode = 400;
                        System.debug('============= response : ' + JSON.serialize(objResponseWrapper));
                        return;
                        }
                    }                        
             }
   
     }
            
 }
  

 public class ResponseWrapper {
        public String status;
        public String statusCode;
        public String errorMessage;

        public ResponseWrapper() {
            this.status = '';
            this.statusCode = '';
            this.errorMessage = '';
        }
       }
}