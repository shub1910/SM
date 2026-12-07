/*
* @Author : Jayprakash Bharti
* @CreatedDate : 19th June 2025
* @Description : 
* @TestClass : PM_PropertyMasterServiceTest
*/

/*****************************************************************************************************
* Version       Author      Date            Comment       
* 1.0           Jayprakash  JUN2025        	First Draft
*****************************************************************************************************/

public class PM_PropertyMasterServiceHelper {

    public static List<PropertyMasteWrprNew> getPayloadByInventories(Set<Id> invIds){
        List<Inventory__c> lstInv;
        Map<Id, List<Inventory__c>> mapInv = new Map<Id, List<Inventory__c>>();
        
        System.debug('Check inv set '+invIds);
        if(invIds !=null && invIds.size() > 0){
            
            lstInv =  [SELECT Id, Name, Premise_Number__c, Alias__c, Unit_Name__c, Unit_Code__c,OIC_Paas_Id__c,
                                     Unit_Type__c, Inventory_Status__c, Area_sqft__c,LastModifiedDate ,
                                     CreatedBy.Name, LastModifiedBy.Name, Project__c, Project__r.Operating_Unit__c,
                                     Project__r.Operating_Unit__r.Name, Project__r.Project_Id_Foreign_Key__c,
                                     Project__r.Name, Project__r.Plot_Number__c, Project__r.CreatedBy.Name, Project__r.Project_Code__c,
                                     Project__r.LastModifiedBy.Name, Project__r.OracleProjectId__c,
                                     Building__c, Building__r.Name, Building__r.Building_Code__c, Floor__c, Floor__r.Name, Floor__r.Floor_Code__c,
                                     Start_Date__c, End_Date__c, Unit_Price_Number__c, Unit_Selling_Price__c, Min_Selling_Price__c,
                                     (select id, name from Sales_Bookings__r) , 
                                     (select id, name from Customer_Units__r) 
                                     FROM Inventory__c WHERE Id IN : invIds
                                     AND Project__c != ''];
        }
        
        List<PropertyMasteWrprNew> payLoad = new List<PropertyMasteWrprNew>();
        
        for(Inventory__c inv : lstInv){
            
            PropertyMasteWrprNew propMastWrap = new PropertyMasteWrprNew();
            
            propMastWrap.RecordId = inv.Id;
            propMastWrap.PaasId = inv.OIC_Paas_Id__c!=null?inv.OIC_Paas_Id__c:'';
            propMastWrap.BusinessUnit = inv.Project__r.Operating_Unit__r != null ? inv.Project__r.Operating_Unit__r.Name : '';
            propMastWrap.ProjectNumber = inv.Project__r.Project_Code__c != null ? inv.Project__r.Project_Code__c : '';
            propMastWrap.ProjectName = inv.Project__r.Name != null ? inv.Project__r.Name : inv.Project__r.Name;
            propMastWrap.BuildingName = inv.Building__c != null ? inv.Building__r.Name : '' ;
            propMastWrap.BuildingNumber = inv.Building__c != null ? inv.Building__r.Building_Code__c : '' ;
            propMastWrap.FloorName = inv.Floor__c != null ? inv.Floor__r.Name : '';
            propMastWrap.FloorNumber = inv.Floor__c != null ? inv.Floor__r.Floor_Code__c : '';
            propMastWrap.UnitName = inv.Unit_Name__c != null ? inv.Unit_Name__c : '';
            propMastWrap.UnitNumber =inv.Unit_Code__c != null ? inv.Unit_Code__c : '';
            propMastWrap.UnitStartDate = yyyymmddDateFormat(inv.Start_Date__c);
            propMastWrap.UnitEndDate = yyyymmddDateFormat(inv.End_Date__c);
            propMastWrap.SqFt = inv.Area_sqft__c != null ? String.valueOf(inv.Area_sqft__c) : '';
            propMastWrap.UpdatedDateOfUnit = yyyymmddDateTimeFormat(inv.LastModifiedDate );
            propMastWrap.UnitDescription = '';
            propMastWrap.SoldStatus = '';
            propMastWrap.GrossSalePrice = inv.Unit_Price_Number__c != null ? String.valueOf(inv.Unit_Price_Number__c) : '';
            propMastWrap.NetSalePrice = inv.Unit_Selling_Price__c != null ? String.valueOf(inv.Unit_Selling_Price__c) : '';
            propMastWrap.MinimumSellingPrice = inv.Min_Selling_Price__c != null ? String.valueOf(inv.Min_Selling_Price__c) : '';
            propMastWrap.status = inv.Inventory_Status__c != null ? inv.Inventory_Status__c : inv.Inventory_Status__c;
            propMastWrap.RealisedCollections = '';
            propMastWrap.OqoodStatus = '';
            propMastWrap.SpaStatus = '';
            
            payLoad.add(propMastWrap);
            
        }
        System.debug('Check Payload >> '+payload);
        
        if(payLoad.size() > 0){
            return payload;
        }else{
            return null;
        }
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
    
    
    public class PropertyMasteWrprNew{
        public String RecordId;
        public String PaasId;
        public String BusinessUnit;
        public String ProjectNumber;
        public String ProjectName;
        public String BuildingName;
        public String BuildingNumber;
        public String FloorName;
        public String FloorNumber;
        public String UnitName;
        public String UnitNumber;
        public String UnitStartDate;
        public String UnitEndDate;
        public String SqFt;
        public String UpdatedDateOfUnit;
        public String UnitDescription;
        public String SoldStatus;
        public String GrossSalePrice;
        public String NetSalePrice;
        public String MinimumSellingPrice;
        public String Status;
        public String RealisedCollections;
        public String OqoodStatus;
        public String SpaStatus;
    }   
}