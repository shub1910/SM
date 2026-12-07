public class RevenueRecognitionHelper {
    
    //RevenueRecognitionHelper.getPayloadForCustomerUnit(new Set<ID>{''});
    public static List<RevenueRecognitionWrpr> getPayloadForCustomerUnit(Set<Id> custUnitIds){
        List<Customer_Unit__c> customerUnits;
        Map<Id, List<Customer_Unit__c>> mapInv = new Map<Id, List<Customer_Unit__c>>();
        
        System.debug('Check custUnitIds '+custUnitIds);
        if(custUnitIds !=null && custUnitIds.size() > 0){
            
            
            
            customerUnits = [SELECT Id, 
						Project__c, Project__r.Operating_Unit__c, Project__r.Operating_Unit__r.Name, Project__r.Operating_Unit__r.Business_Unit_Id__c,Project__r.OracleProjectId__c,  Project__r.Plot_Number__c, Project__r.Name,
						Alias__c, Name, Status__c, Customer_Unit_Code__c, Unit_Type__c, CreatedBy.Name, LastModifiedBy.Name, CreatedDate, LastModifiedDate, 
						Account__c,Account__r.id,Account__r.name,
                        Sellable_Area_Sqft__c,Gross_Area_Sq_Ft__c,Selling_Price_Inclusive_VAT__c,Admin_Fee__c,Other_Charges_Number__c , 
						Unit_Active__c,Realise_Collection__c,Total_Invoiced_Amount__c,Registration_Fees_Number__c,
						Sales_Booking__r.Oqood_Status__c 
						
						FROM Customer_Unit__c 
						WHERE Id IN : custUnitIds
                    ];
        }
        
        List<RevenueRecognitionWrpr> payLoad = new List<RevenueRecognitionWrpr>();
        
        
        for(Customer_Unit__c custUnit : customerUnits){
            
            RevenueRecognitionWrpr obj = new RevenueRecognitionWrpr();
            
            obj.recordId = custUnit.Id;
            obj.businessUnitId = custUnit.Project__r.Operating_Unit__r.Business_Unit_Id__c !=null ? custUnit.Project__r.Operating_Unit__r.Business_Unit_Id__c:'';
            obj.projectId = custUnit.Project__r.OracleProjectId__c != null ? custUnit.Project__r.OracleProjectId__c : '';
            obj.Period = getPeritodStr(Date.today());
            obj.unitNumber = custUnit.name;
            obj.CustomerCode = custUnit?.Account__r?.id!=null ? custUnit.Account__r.id:'';
            obj.customerName = custUnit?.Account__r?.name!=null? custUnit.Account__r.name :'';
            
            
            obj.AreaSqft = custUnit.Gross_Area_Sq_Ft__c;
            obj.PropertySalePrice = custUnit.Selling_Price_Inclusive_VAT__c;
            obj.OqoodFeeCharged = custUnit.Registration_Fees_Number__c;
            obj.AdminFeeCharged =custUnit.Admin_Fee__c;
            obj.OtherCharges = custUnit.Other_Charges_Number__c;
            
            
            
            obj.OqoodStatus = custUnit.Sales_Booking__r.Oqood_Status__c;
            obj.SaleableUnits = custUnit.Unit_Active__c;
            obj.AmountReceived = integer.valueOf(custUnit.Realise_Collection__c)>0? String.valueOf(custUnit.Realise_Collection__c):'0';
            obj.InvoicesTillDateAmount = custUnit.Total_Invoiced_Amount__c;
            obj.CommissionsAsset ='1';
            
            payLoad.add(obj);
            
            //obj.businessUnitName = custUnit.Project__r.Operating_Unit__r.Name != null? custUnit.Project__r.Operating_Unit__r.Name :'';
            //obj.customerId = Account__r.id!=null ? Account__r.id!=null:'';
            // obj.projectNumber = custUnit.Project__r.Project_Code__c != null ? custUnit.Project__r.Project_Code__c : '';
            // obj.projectName = custUnit.Project__r.Name != null ? custUnit.Project__r.Name : custUnit.Project__r.Name;
            
            //obj.lastStatusDate = yyyymmddDateTimeFormat(custUnit.CreatedDate);
            //obj.remarks = '';//inv.LastModifiedBy.Name;
            //obj.createdBy = custUnit.CreatedBy.Name;
            //obj.CommissionsAsset = custUnit.LastModifiedBy.Name;
            
            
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
        public String RecordId; //": "199",
        public String BusinessUnitId; //": "300000004671244",
        public String Period; //": "Feb-25",
        public String ProjectId; //": "300000006573305",
        public String UnitNumber; //": "999",
        public String CustomerName; //": "John Doe",
        public String CustomerCode; //": "001",
        public Decimal AreaSqft; //": 1500,
        public Decimal PropertySalePrice; //": 350000,
        public Decimal OqoodFeeCharged; //": 5000,
        public Decimal AdminFeeCharged; //": 3000,
        public Decimal OtherCharges; //": 2000,
        public String OqoodStatus; //": "Approved",
        public String SaleableUnits; //": "Yes",
        public String AmountReceived; //": "100000",
        public Decimal InvoicesTillDateAmount; //": 200000,
        public String CommissionsAsset; //": "1"
        
    }
    
    
    public class RevenueRecognitionWrpr_old{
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
        
        //  public List<LineWrpr> lines = new List<LineWrpr>();
        
    }
    
    public class LineWrpr_old{
        public String checkCreationDate;
        public String documentDate;
        public String maturityDate;
        public String statusDate;
        public String historyStatus;
        public String remarks;
        public String createdBy;
        public String lastUpdatedBy;
        
        
    }
}