public class CustomerUnitHelper {
	
	public static List<RevenueRecognitionWrpr> getPayloadForCustomerUnit(Set<Id> custUnitIds){
        List<Customer_Unit__c> customerUnits;
        Map<Id, List<Customer_Unit__c>> mapInv = new Map<Id, List<Customer_Unit__c>>();
        
        System.debug('Check custUnitIds '+custUnitIds);
        if(custUnitIds !=null && custUnitIds.size() > 0){
            
			customerUnits = [SELECT Id, 
						Project__c, Project__r.Operating_Unit__c, Project__r.Operating_Unit__r.Name, Project__r.OracleProjectId__c, Project__r.Plot_Number__c, Project__r.Name,
						Alias__c, Name, Status__c, Customer_Unit_Code__c, Unit_Type__c, CreatedBy.Name, LastModifiedBy.Name, CreatedDate, LastModifiedDate
						FROM Customer_Unit__c 
						WHERE Id IN : custUnitIds
                    ];
        }
        
        List<RevenueRecognitionWrpr> payLoad = new List<RevenueRecognitionWrpr>();
        
        for(Customer_Unit__c custUnit : customerUnits){

            RevenueRecognitionWrpr obj = new RevenueRecognitionWrpr();
            //payLoad.add(obj);
            obj.recordId = custUnit.Id;
            
            if(custUnit.Project__r.Operating_Unit__c != null){
                obj.businessUnitName = custUnit.Project__r.Operating_Unit__r.Name;
                obj.businessUnitId = custUnit.Project__r.Operating_Unit__c;
            }else{
                obj.businessUnitId = '';
                obj.businessUnitId = '';
            }
            
			obj.customerId = '';//custUnit.Id;
			obj.customerName = '';//custUnit.Name;
            obj.projectId = custUnit.Project__r.OracleProjectId__c != null ? custUnit.Project__r.OracleProjectId__c : '';
            obj.projectNumber = custUnit.Project__r.Plot_Number__c != null ? custUnit.Project__r.Plot_Number__c : '';
            obj.projectName = custUnit.Project__r.Name != null ? custUnit.Project__r.Name : custUnit.Project__r.Name;
			obj.checkId = '';
			obj.checkNumber = '';
			obj.unitId = custUnit.Id;
			obj.unitNumber = custUnit.Customer_Unit_Code__c;
			obj.documentDate = yyyymmddDateTimeFormat(custUnit.CreatedDate);
			obj.maturityDate = yyyymmddDateTimeFormat(custUnit.CreatedDate);
			obj.currentStatus = custUnit.Status__c;
			obj.lastStatusDate = yyyymmddDateTimeFormat(custUnit.CreatedDate);
			obj.remarks = '';//inv.LastModifiedBy.Name;
			obj.createdBy = custUnit.CreatedBy.Name;
            obj.lastUpdatedBy = custUnit.LastModifiedBy.Name;
            
			payLoad.add(obj);
            
        }
        System.debug('Check Payload >> '+payload);
        
        if(payLoad.size() > 0){
            return payload;
        }else{
            return null;
        }
    }
    
    public static String getPeritodStr(Date dt){
        return (Utility.getMonthName(dt.month()) + '-' +String.valueOf(dt.year()).subString(2,4));
     }
 
     public static string yyyymmddDateFormat(Date dt){
        if(dt==null)
            return null;

         return dt.year()+'-'+String.valueOf(Integer.valueOf(dt.month())).leftPad(2, '0')+'-'+String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');// String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');
   
     }
     public static string yyyymmddDateTimeFormat(Datetime dt){
        if(dt==null)
            return null;

         return dt.year()+'-'+String.valueOf(Integer.valueOf(dt.month())).leftPad(2, '0')+'-'+String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');// String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');
   
     }


    public class RevenueRecognitionWrpr{
        public String recordId;
        public String businessUnitId;
        public String businessUnitName;
		public String customerId;
        public String customerName;
        public String projectId;
        public String projectNumber;
        public String projectName;
		public String checkId;
        public String checkNumber;
		public String unitId;
        public String unitNumber;
		public String documentDate;
		public String maturityDate;
        public String currentStatus;
        public String lastStatusDate;
        public String remarks;
        public String createdBy;
        public String lastUpdatedBy;
        
        //public List<LineWrpr> lines = new List<LineWrpr>();
        
       /* public PropertyMasteWrpr() {
           "recordId": 2,
  "businessUnitId": 101,
  "businessUnitName": "Sample Business Unit",
  "customerId": 202,
  "customerName": "Sample Customer Name",
  "projectId": 303,
  "projectNumber": "PRJ-7890",
  "projectName": "Sample Project Name",
  "checkId": 404,
  "checkNumber": "CHK-12345",
  "unitId": 505,
  "unitNumber": "UNIT-789",
  "documentDate": "2024-12-04",
  "maturityDate": "2025-12-04",
  "currentStatus": "Active",
  "lastStatusDate": "2024-12-01",
  "remarks": "Some important remarks",
  "createdBy": "admin",
  "lastUpdatedBy": "user123",
        }*/
    }
    
    public class LineWrpr{
        public String checkCreationDate;
        public String documentDate;
        public String maturityDate;
        public String statusDate;
        public String historyStatus;
        public String remarks;
        public String createdBy;
        public String lastUpdatedBy;
        
       /* public LineWrpr() {
             "checkCreationDate": "2024-12-01",
      "documentDate": "2024-12-05",
      "maturityDate": "2025-11-30",
      "statusDate": "2024-12-02",
      "historyStatus": "Pending",
      "remarks": "Another line remark",
      "createdBy": "admin",
      "lastUpdatedBy": "user789"
        }*/
    }
}