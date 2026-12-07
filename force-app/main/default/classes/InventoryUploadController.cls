public class InventoryUploadController {
    
    @AuraEnabled
    public static Map<String, String> getFloorIds(List<String> floorNames, String buildId){
        Map<String,String> floorNameToIdMap= new Map<String,String>();
        Set<String> floorNameSet = new Set<String> (floorNames);
        for(Floor__c floor: [SELECT Id,Name,Floor_Code__c FROM Floor__c WHERE Name IN :floorNameSet AND Building__c =: buildId]){
            floorNameToIdMap.put(floor.Name,floor.Id);
        }
        return floorNameToIdMap;
    }
    public static Map<String, String> getsalesuserIds(List<String> salesuserNames){
        Map<String,String> salesuserNameToIdMap= new Map<String,String>();
        for(User user1: [SELECT Id,Name FROM User WHERE Name IN :salesuserNames]){
            salesuserNameToIdMap.put(user1.Name,user1.Id);
        }
        return salesuserNameToIdMap;
    }
    
    public static Map<String, String> getbrokerIds(List<String> brokerNames){
        Map<String,String> brokerNameToIdMap= new Map<String,String>();
        for(Agency__c broker: [SELECT Id,Name FROM Agency__c WHERE Name IN :brokerNames]){
            brokerNameToIdMap.put(broker.Name,broker.Id);
        }
        return brokerNameToIdMap;
    }
    
    
    public class InventoriesWrapper{
        public List<InventoryWrapper> inventories;
    }
    
    public class InventoryWrapper{
        
        public String id;
        public String apartmentType;
        public String areasqft;
        public String areasqmt;
        public String floorName;
        public String buildName;
        public String floorunitName;
        public String buildingId;
        public String floorPlan;
        public String furnished;
        public String guestRoom;
        public String inventoryStatus;
        public String laundryRoom;
        public String Alias;
        public String maidsRoom;
        public String noofBedrooms;
        public String noofBathrooms;//this is a integer field but  json giving blank value if cell is empty,so to manage the error we gave variable type asString and value will be converted to integer while mapping.
        public String parkingslot;//
        public String plotPlan;
        public String premiseNumber;
        public String storage;
        public String terraceAreaSqft;
        public String terraceAreaSqmt;
        public String unitCode;
        public String unitName;
        public String unitPlan;
        public String unitType;
        public String usageType;
        public String floorId;
        public String endDate;
        public String projectId;
        public String projectname;
        public String Unitview;
        public String BrokerName;
        public String Brokerid;
        public String salesexecutiveid;
        public String buisnesstype;
        public String unitcategory;
        public String plotarea_insqmeter;
        public String plotarea_insqft;
        public String builtup_area_insqmeter;
        public String builtup_area_insqft;
        public String unitPrice;
        public String MinimumSellingPrice;
        public String GrossArea;
        public String eventid;
        public String roadsize;
        public String unitposition;
        public String salesperson;
        public String salespersonid;
        public String startdate;
        public String internalareasqmt;
        public String Classification;
        public String TokenAmount;
        // public String NoOfParking; //Changes made by Arundhati on 30-sep-2024 and removed field.
        // public date enddate;
        
    }
    
    
    public class InventoryUpsertResponse{
        
        @AuraEnabled   public Boolean isSuccess {get; set;}
        @AuraEnabled   public Integer noOfSuccessRecords {get; set;}
        @AuraEnabled   public Integer noOfFailedRecords {get; set;}
        @AuraEnabled   public Integer noOfSuccessfulRecords {get; set;}
        @AuraEnabled   public String apexError {get; set;}
        @AuraEnabled   public List<FailedRecordsWrapper> failedRecords {get; set;}
        
    }
    
    public class FailedRecordsWrapper{
        @AuraEnabled   public String unitCode {get; set;}
        @AuraEnabled   public List<String> errorFields {get; set;}
        @AuraEnabled   public String errorMessage {get; set;}
    }
    
    
    @AuraEnabled
    public static InventoryUpsertResponse  upsertInventories(String jsonData ,String recordIds){
        system.debug('jsonData...'+jsonData);
        
        try{
            InventoriesWrapper wrapper= (InventoriesWrapper) JSON.deserialize(jsonData, InventoriesWrapper.class);
            
            List<String> floorNameList= new List<String>();
            List<String> brokernameList=new List<String>();
            List<String> salesusernameList=new List<String>();
            for(InventoryWrapper iw: wrapper.inventories){
                if(!String.isblank(iw.floorName)){
                    floorNameList.add(iw.floorName);
                    brokernameList.add(iw.BrokerName);
                    salesusernameList.add(iw.salesperson);
                }
            }
            
            Map<String,String> floorNameToIdMap= getFloorIds(floorNameList, recordIds);
            Map<String,String> salesusernameToIdMap= getsalesuserIds(salesusernameList);
            Map<String,String> brokerCodeToIdMap= getbrokerIds(brokernameList);
            system.debug('hh'+salesusernameToIdMap);
            List< Building__c> building= [SELECT Id,Name,Building_Code__c,Project__c FROM Building__c WHERE Id =:recordIds];
            for(InventoryWrapper iw: wrapper.inventories){
                if(!String.isblank(iw.floorName)){
                    iw.floorId=  floorNameToIdMap.get(iw.floorName==NULL?'': iw.floorName);
                    iw.buildingId=  recordIds;//ldNameToIdMap.get(iw.buildName==NULL?'': iw.buildName);
                    iw.projectId= building[0].Project__c; //projectCodeToIdMap.get(iw.Projectname==null?'':iw.Projectname);
                    iw.Brokerid=brokerCodeToIdMap.get(iw.BrokerName==null?'':iw.BrokerName);
                    iw.salespersonid=salesusernameToIdMap.get(iw.salesperson==null?'':iw.salesperson);
                    
                }
            }
            system.debug(wrapper.inventories);
            
            List<Inventory__c> inventoriesList= new List<Inventory__c>();
            
            for(InventoryWrapper iw: wrapper.inventories){
                if(!String.isblank(iw.floorName)){
                    Inventory__c inv= new Inventory__c();
                    
                    inv.Building__c= iw.buildingId;
                    inv.Floor__c = iw.floorId;
                    inv.Unit_Code__c= iw.unitCode;
                    inv.Unit_Name__c= iw.unitName;
                    //  inv.Area_sqft__c= iw.areasqft;
                    //Changes done by Arundhati on 30-sep-2024 and changed field name from Apartment type to Topology and made it as pickList.
                    // inv.Apartment_Type__c= iw.apartmentType;
                    inv.Topology__c= iw.apartmentType;
                    // inv.Floor_Plan__c= iw.floorPlan;
                    inv.Furnished__c= iw.furnished;
                    inv.Guest_Room__c= iw.guestRoom;
                    inv.Inventory_Status__c= iw.inventoryStatus;
                    inv.Laundry_Room__c =iw.laundryRoom;
                    inv.Alias__c =iw.Alias;
                    inv.Maid_s_Room__c= iw.maidsRoom;
                    inv.No_of_Bedrooms__c= iw.noofBedrooms;
                    
                    inv.Premise_Number__c= iw.premiseNumber;
                    inv.Storage__c= iw.storage;
                    // inv.Parking_Number__c= iw.NoOfParking;//Changes made by Arundhati on 30-sep-2024 and removed field
                    inv.Parking_Number__c= iw.parkingslot;
                    //  inv.Terrace_Area__c=(!String.isblank(iw.terraceAreaSqft)) ?integer.valueof(iw.terraceAreaSqft):null;
                    
                    inv.Unit_Type__c= iw.unitType;
                    inv.Usage_Type__c= iw.usageType;
                    inv.Unit_Price_Number__c= (iw.unitPrice!=null || iw.unitPrice!='') ? Decimal.valueOf(iw.unitPrice) : null;
                    inv.Gross_Area__c= (iw.GrossArea!=null || iw.GrossArea!='') ? Decimal.valueOf(iw.GrossArea) : null;
                    inv.Min_Selling_Price__c= (iw.MinimumSellingPrice!=null || iw.MinimumSellingPrice!='') ? Decimal.valueOf(iw.MinimumSellingPrice) : null;
                    inv.Project__c= iw.projectId;
                    inv.Unit_View__c=iw.Unitview;
                    inv.Bank_Name__c=iw.BrokerName;
                    inv.Sales_Executive__c=iw.salesexecutiveid;//
                    inv.Business_Type__c=iw.buisnesstype;
                    inv.Unit_Category__c=iw.unitcategory;
                    inv.Token_Amount__c=Decimal.valueof(iw.TokenAmount);
                    inv.Classification__c=iw.Classification;
                    inv.No_of_Bathrooms__c=(!String.isblank(iw.noofBathrooms))? integer.valueof(iw.noofBathrooms):null;
                    inv.Parking_slot__c= (!String.isblank(iw.parkingslot))? integer.valueof(iw.parkingslot):null;
                    
                    
                    inv.Plot_Area_in_Square_Meter__c=(!String.isblank(iw.plotarea_insqmeter)) ?Decimal.valueof(iw.plotarea_insqmeter).setScale(2):(!String.isblank(iw.plotarea_insqft)) ?(Decimal.valueof(iw.plotarea_insqft)* 0.09290304).setScale(2):null;
                    inv.Plot_Area_in_Square_Feet__c=(!String.isblank(iw.plotarea_insqft)) ?Decimal.valueof(iw.plotarea_insqft).setScale(2):(!String.isblank(iw.plotarea_insqmeter)) ?(Decimal.valueof(iw.plotarea_insqmeter)/ 0.09290304).setScale(2):null;
                    
                    inv.Built_Up_area__c=(!String.isblank(iw.builtup_area_insqmeter))?Decimal.valueof(iw.builtup_area_insqmeter).setScale(2):(!String.isblank(iw.builtup_area_insqft))?(Decimal.valueof(iw.builtup_area_insqft)* 0.09290304).setScale(2):null;
                    inv.Built_Up_area_sqft__c=(!String.isblank(iw.builtup_area_insqft)) ?Decimal.valueof(iw.builtup_area_insqft).setScale(2):(!String.isblank(iw.builtup_area_insqmeter)) ?(Decimal.valueof(iw.builtup_area_insqmeter)/ 0.09290304).setScale(2):null;
                    
                    inv.Area_sqmt1__c=(!String.isblank(iw.areasqmt))?Decimal.valueof(iw.areasqmt).setScale(2):(!String.isblank(iw.areasqft))?(Decimal.valueof(iw.areasqft)* 0.09290304).setScale(2):null;
                    inv.Area_sqft__c=(!String.isblank(iw.areasqft)) ?Decimal.valueof(iw.areasqft).setScale(2):(!String.isblank(iw.areasqmt)) ?(Decimal.valueof(iw.areasqmt)/ 0.09290304).setScale(2):null;
                    
                    inv.Terrace_Area_Sqmt1__c=(!String.isblank(iw.terraceAreaSqmt))?Decimal.valueof(iw.terraceAreaSqmt).setScale(2):(!String.isblank(iw.terraceAreaSqft))?(Decimal.valueof(iw.terraceAreaSqft)* 0.09290304).setScale(2):null;
                    inv.Terrace_Area__c=(!String.isblank(iw.terraceAreaSqft)) ?Decimal.valueof(iw.terraceAreaSqft).setScale(2):(!String.isblank(iw.terraceAreaSqmt)) ?(Decimal.valueof(iw.terraceAreaSqmt)/ 0.09290304).setScale(2):null;
                    
                    
                    inv.Road_Size__c=iw.roadsize;
                    inv.Unit_Position__c=iw.unitposition;
                    inv.User__c=iw.salespersonid;
                    
                    if (!String.isBlank(iw.startDate) && !String.isBlank(iw.endDate)) {
                        String[] startDeteValue = iw.startDate.split('-');
                        String[] endDeteValue = iw.endDate.split('-');
                        
                        inv.Start_Date__c = startDeteValue[0].length() == 4 ? Date.valueOf(iw.startDate) : date.newInstance(Integer.valueOf(startDeteValue[2]), Integer.valueOf(startDeteValue[1]),Integer.valueOf(startDeteValue[0]));
                        inv.Start_Date__c = endDeteValue[0].length() == 4 ? Date.valueOf(iw.endDate) : date.newInstance(Integer.valueOf(endDeteValue[2]), Integer.valueOf(endDeteValue[1]),Integer.valueOf(endDeteValue[0]));
                        
                    }
                    inventoriesList.add(inv);
                    system.debug(inventoriesList);
                }
            }
            
            
            Database.UpsertResult[] result= Database.upsert(inventoriesList,false);
            
            system.debug('result....'+result);
            system.debug(wrapper);
            InventoryUpsertResponse response =new InventoryUpsertResponse();
            response.isSuccess=false;
            response.noOfFailedRecords=0;
            response.noOfSuccessfulRecords = 0;
            
            List<FailedRecordsWrapper> errorsList= new List<FailedRecordsWrapper>();
            for(Integer i=0;i<result.size();i++){
                if (result[i].getErrors().size() != 0) {
                    system.debug(result[i].getErrors());
                    system.debug('IN ERROR PART');
                    // response.isSuccess = false;
                    response.isSuccess=(response.isSuccess==true)?true:false;
                    FailedRecordsWrapper frw = new FailedRecordsWrapper();
                    //frw.id= result[i].getId();
                    //frw.errorMessage='';
                    system.debug('ERROR HERE:: ' + inventoriesList[i]);
                    
                    // Assuming getFields() returns a List<String>
                    frw.errorFields = result[i].getErrors()[0].getFields(); // Assuming there's only one error
                    
                    // frw.unitCode = inventoriesList[i].Unit_Code__c;
                    frw.errorMessage = result[i].getErrors()[0].getMessage(); // Assuming there's only one error
                    
                    response.noOfFailedRecords += 1;
                    errorsList.add(frw);
                }else{
                    response.noOfSuccessfulRecords += 1;
                    response.isSuccess = true;
                    //successfulRecordsIds.add(result[i].getId());
                }
            }
            
            response.failedRecords= errorsList;
            system.debug('resonce'+response);
            
            return response;
        }
        catch(Exception e){
            system.debug('INSIDE CATCH PART');
            system.debug('Exception Type: ' + e.getTypeName());
            system.debug('Exception ' + e.getMessage());
            system.debug('Line Number ' + e.getLineNumber());
            system.debug(e.getMessage());
            InventoryUpsertResponse response= new InventoryUpsertResponse();
            response.isSuccess=false;
            response.apexError= e.getMessage();
            return response;
        }
    }
    
    @AuraEnabled
    public static Map<String,String> getFieldName(String columns){
        system.debug('k'+columns);
        
        /*    try{
            Inventory_Upload_Metadata__mdt inventoryFields = [SELECT MasterLabel, QualifiedApiName, Field_Label__c FROM Inventory_Upload_Metadata__mdt WHERE MasterLabel=:columns LIMIT 1];
            
            return inventoryFields.Field_Label__c;
            
        }catch(Exception e){
            return e.getMessage();
        } */
        Map<String,String> response= new Map<String,String>();
        List<String> columnNames= columns.replace('[','').replace(']','').replace('"','\'').split(',');
        
        system.debug(columnNames);
        
        List<Inventory_Upload_Metadata__mdt> metadata= [SELECT MasterLabel, QualifiedApiName,Apex_Variable_Name__c, Field_Label__c FROM Inventory_Upload_Metadata__mdt where Object_Api_Name__c='Inventory__c' ];
        if(metadata.size()>0){
            for(Inventory_Upload_Metadata__mdt mdt: metadata){
                response.put(mdt.Field_Label__c, mdt.Apex_Variable_Name__c);
            }
            return response;
        } else {
            return new Map<String,String>{'Error'=>'Error in response'};
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Inventory__c> Pending_inventoryList(){
        List<Inventory__c>pending_inventoryList_rec=[select Id ,Name,Approval_Status__c ,Building__r.Name, Project__r.Name, Owner.Name from Inventory__c where Approval_Status__c='Pending for Approval'   WITH SECURITY_ENFORCED  ];
        return pending_inventoryList_rec;
    }
    
    @AuraEnabled()
    public static void approval_action(List<Inventory__c> inventory_List,String action){
        
        List<Inventory__c>updated_inventoryList=new List<Inventory__c>();
        for(Inventory__c each_inventory_List:inventory_List){
            if(action=='approve'){
                each_inventory_List.Approval_Status__c='Approved';
                updated_inventoryList.add(each_inventory_List);
            }
            if(action=='reject'){
                each_inventory_List.Approval_Status__c='Rejected';
                updated_inventoryList.add(each_inventory_List);
            }
        }
        system.debug('Listofprice'+updated_inventoryList);
        if (!updated_inventoryList.isEmpty()){
            update updated_inventoryList;
        }
        // return updated_priceList;
    }
}