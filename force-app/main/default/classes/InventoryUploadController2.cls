public class InventoryUploadController2 {
    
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
        
        public String salespersonid;
        public String BrokerName;
        public String salesperson;
        public String Brokerid;
        public String projectId;
        public String buildingId;
        public String floorName;
        public String floorId;
        public String tokenAmount;
        public String endDateYYYYMMDD;
        public String startDateYYYYMMDD;
        public String priceSQM;
        public String areasqft;
        public String areasqmt;
        public String builtUpAreasqmt;
        public String builtUpAreasqft;
        public String commonAreasqft;
        public String commonAreasqmt;
        public String extraSaleableArea;
        public String grossAreasqft;
        public String grossFloorArea;
        public String grossFloorAreaSqft;
        public String grossFloorAreaSqmt;
        public String maxPermisableAreaInSquareMeter;
        public String minimumSellingPrice;
        public String oldMinimumSellingPrice;
        public String oldUnitPrice;
        public String plotAreaInSquareFeet;
        public String plotAreaInSquareMeter;
        public String rERALocationArea;
        public String storeAreasqft;
        public String storeAreasqmt;
        public String balconyAreaSqft;
        public String balconyAreaSqmt;
        public String totalBuiltUpAreaSqft;
        public String totalBuiltUpAreaSqm;
        public String unitPriceAED;
        public String inventoryPrice;
        public String fARAreaInSquareFeet;
        public String fARAreaInSquareMeter;
        public String maxPermisableAreaInSquareFeet;
        public String maxSaleableAreaInSquareFeet;
        public String maxSaleableAreaInSquareMeter;
        public String noofBathrooms;
        public String parkingAllocation;
        public String unitSellingPrice;
        public String recordID;
        public String applicableDiscount;
        public String headOfSalesDiscount;
        public String salesExecutiveDiscount;
        public String salesManagerDiscount;
        public String rOI;
        public String classification;
        public String currencyType;
        public String inventoryStatus;
        public String noOfBedrooms;
        public String genericInventory;
        public String isJV;
        public String typology;
        public String type;
        public String unitType;
        public String permittedUsage;
        public String wingClassification;
        public String bankName;
        public String dEWANumber;
        public String parkingNumber;
        public String roadSize;
        public String unitName;
        public String odooId;
        public String storeNumber;
        public String marketingName;
        public String furnished;
        public String storage;
        public String businessType;
        public String unitCategory;
        public String doorPosition;
        public String unitCode;
        public String bankAccountName;
        public String bankBranch;
        public String floorPlan1Size;
        public String floorPlan2Size;
        public String floorPlan3Size;
        public String floorPlan4Size;
        public String guestRoom;
        public String laundryRoom;
        public String leaseHoldProperty;
        public String maidSRoom;
        public String plotPlanSize;
        public String plotSharingArea;
        public String dEWAPremiseNumber;
        public String saleType;
        public String salesExecutiveText;
        public String shellAndCore;
        public String studyRoom;
        public String unitPlanName;
        public String unitPlanSize;
        public String doorView;
        public String oracleRefId;
        public String apartmentType;
        public String accountIBAN;
        public String bankAccountNumber;
        public String swiftCode;
        public String floorPlan;
        public String floorPlan1URL;
        public String floorPlan2URL;
        public String floorPlan3URL;
        public String floorPlan4URL;
        public String imageURL;
        public String plotPlan;
        public String plotPlanURL;
        public String unitPlan;
        public String unitPlanURL;
    }

    public static Inventory__c mapFieldsForUpdate(InventoryWrapper wrapper, Inventory__c inv, String operation) {
        Inventory__c inventory = new Inventory__c();
    
        if (wrapper.tokenAmount != '' && wrapper.tokenAmount != null) {
            inventory.Token_Amount__c = Decimal.valueOf(wrapper.tokenAmount);
        }
    
        if (wrapper.endDateYYYYMMDD != '' && wrapper.endDateYYYYMMDD != null) {
            string modifiedDate =  wrapper.endDateYYYYMMDD.contains('/') ? wrapper.endDateYYYYMMDD.replace('/', '-') : wrapper.endDateYYYYMMDD;
            if (modifiedDate.contains('-') && modifiedDate.indexOf('-') == 2) {
                List<String> endDateValues = modifiedDate.split('-');
                String formattedEndDate = endDateValues[2] + '-' + endDateValues[1] + '-' + endDateValues[0];
                inventory.End_Date__c = Date.valueOf(formattedEndDate);
            } else if (modifiedDate.contains('-')){
                inventory.End_Date__c = Date.valueOf(modifiedDate);
            }
        }
        // inventory.Start_Date__c = wrapper.startDateYYYYMMDD !='' ? Date.valueOf(wrapper.startDateYYYYMMDD) : null;
        if (wrapper.startDateYYYYMMDD != '' && wrapper.startDateYYYYMMDD != null) {
            string modifiedDate =  wrapper.startDateYYYYMMDD.contains('/') ? wrapper.startDateYYYYMMDD.replace('/', '-') : wrapper.startDateYYYYMMDD;
            if (modifiedDate.contains('-') && modifiedDate.indexOf('-') == 2) {
                List<String> startDateValues = modifiedDate.split('-');
                String formattedstartDate = startDateValues[2] + '-' + startDateValues[1] + '-' + startDateValues[0];
                inventory.Start_Date__c = Date.valueOf(formattedstartDate);
            } else if (modifiedDate.contains('-')){
                inventory.Start_Date__c = Date.valueOf(modifiedDate);
            }
        }
    
        if (wrapper.priceSQM != '' && wrapper.priceSQM != null) {
            inventory.Price_SQM__c = Decimal.valueOf(wrapper.priceSQM);
        }
    
        if (wrapper.areasqft != '' && wrapper.areasqft != null) {
            inventory.Area_sqft__c = Decimal.valueOf(wrapper.areasqft);
        }
    
        if (wrapper.areasqmt != '' && wrapper.areasqmt != null) {
            inventory.Area_sqmt1__c = Decimal.valueOf(wrapper.areasqmt);
        }
    
        if (wrapper.builtUpAreasqmt != '' && wrapper.builtUpAreasqmt != null) {
            inventory.Built_Up_area__c = Decimal.valueOf(wrapper.builtUpAreasqmt);
        }
    
        if (wrapper.builtUpAreasqft != '' && wrapper.builtUpAreasqft != null) {
            inventory.Built_Up_area_sqft__c = Decimal.valueOf(wrapper.builtUpAreasqft);
        }
    
        if (wrapper.commonAreasqft != '' && wrapper.commonAreasqft != null) {
            inventory.Common_area_sqft__c = Decimal.valueOf(wrapper.commonAreasqft);
        }
    
        if (wrapper.commonAreasqmt != '' && wrapper.commonAreasqmt != null) {
            inventory.Common_area_sqmt__c = Decimal.valueOf(wrapper.commonAreasqmt);
        }
    
        if (wrapper.extraSaleableArea != '' && wrapper.extraSaleableArea != null) {
            inventory.Extra_Saleable_Area__c = Decimal.valueOf(wrapper.extraSaleableArea);
        }
    
        if (wrapper.grossAreasqft != '' && wrapper.grossAreasqft != null) {
            inventory.Gross_Area__c = Decimal.valueOf(wrapper.grossAreasqft);
        }
    
        if (wrapper.grossFloorArea != '' && wrapper.grossFloorArea != null) {
            inventory.Gross_Floor_Area__c = Decimal.valueOf(wrapper.grossFloorArea);
        }
    
        if (wrapper.grossFloorAreaSqft != '' && wrapper.grossFloorAreaSqft != null) {
            inventory.Gross_Floor_Area_sqft__c = Decimal.valueOf(wrapper.grossFloorAreaSqft);
        }
    
        if (wrapper.grossFloorAreaSqmt != '' && wrapper.grossFloorAreaSqmt != null) {
            inventory.Gross_Floor_Area_sqmt__c = Decimal.valueOf(wrapper.grossFloorAreaSqmt);
        }
    
        if (wrapper.maxPermisableAreaInSquareMeter != '' && wrapper.maxPermisableAreaInSquareMeter != null) {
            inventory.Max_Permisable_Area_in_Square_Meter__c = Decimal.valueOf(wrapper.maxPermisableAreaInSquareMeter);
        }
    
        if (wrapper.minimumSellingPrice != '' && wrapper.minimumSellingPrice != null) {
            inventory.Min_Selling_Price__c = Decimal.valueOf(wrapper.minimumSellingPrice);
        }
    
        if (wrapper.oldMinimumSellingPrice != '' && wrapper.oldMinimumSellingPrice != null) {
            inventory.Old_Minimum_Selling_Price__c = Decimal.valueOf(wrapper.oldMinimumSellingPrice);
        }
    
        if (wrapper.oldUnitPrice != '' && wrapper.oldUnitPrice != null) {
            inventory.Old_Unit_Price__c = Decimal.valueOf(wrapper.oldUnitPrice);
        }
    
        if (wrapper.plotAreaInSquareFeet != '' && wrapper.plotAreaInSquareFeet != null) {
            inventory.Plot_Area_in_Square_Feet__c = Decimal.valueOf(wrapper.plotAreaInSquareFeet);
        }
    
        if (wrapper.plotAreaInSquareMeter != '' && wrapper.plotAreaInSquareMeter != null) {
            inventory.Plot_Area_in_Square_Meter__c = Decimal.valueOf(wrapper.plotAreaInSquareMeter);
        }
    
        if (wrapper.storeAreasqmt != '' && wrapper.storeAreasqmt != null) {
            inventory.Store_area_sqmt__c = Decimal.valueOf(wrapper.storeAreasqmt);
        }
    
        if (wrapper.balconyAreaSqft != '' && wrapper.balconyAreaSqft != null) {
            inventory.Terrace_Area__c = Decimal.valueOf(wrapper.balconyAreaSqft);
        }
    
        if (wrapper.balconyAreaSqmt != '' && wrapper.balconyAreaSqmt != null) {
            inventory.Terrace_Area_Sqmt1__c = Decimal.valueOf(wrapper.balconyAreaSqmt);
        }
    
        if (wrapper.totalBuiltUpAreaSqft != '' && wrapper.totalBuiltUpAreaSqft != null) {
            inventory.Total_Built_up_Area_Sqft__c = Decimal.valueOf(wrapper.totalBuiltUpAreaSqft);
        }
    
        if (wrapper.totalBuiltUpAreaSqm != '' && wrapper.totalBuiltUpAreaSqm != null) {
            inventory.Total_Built_up_Area_Sqm__c = Decimal.valueOf(wrapper.totalBuiltUpAreaSqm);
        }
    
        if (wrapper.inventoryPrice != '' && wrapper.inventoryPrice != null) {
            inventory.Unit_Price_Number__c = Decimal.valueOf(wrapper.inventoryPrice);
        }
    
        if (wrapper.fARAreaInSquareFeet != '' && wrapper.fARAreaInSquareFeet != null) {
            inventory.FAR_Area_in_Square_Feet__c = Decimal.valueOf(wrapper.fARAreaInSquareFeet);
        }
    
        if (wrapper.fARAreaInSquareMeter != '' && wrapper.fARAreaInSquareMeter != null) {
            inventory.FAR_Area_in_Square_Meter__c = Decimal.valueOf(wrapper.fARAreaInSquareMeter);
        }
    
        if (wrapper.maxPermisableAreaInSquareFeet != '' && wrapper.maxPermisableAreaInSquareFeet != null) {
            inventory.Max_Permisable_Area_in_Square_Feet__c = Decimal.valueOf(wrapper.maxPermisableAreaInSquareFeet);
        }
    
        if (wrapper.maxSaleableAreaInSquareFeet != '' && wrapper.maxSaleableAreaInSquareFeet != null) {
            inventory.Max_Saleable_Area_in_Square_Feet__c = Decimal.valueOf(wrapper.maxSaleableAreaInSquareFeet);
        }
    
        if (wrapper.maxSaleableAreaInSquareMeter != '' && wrapper.maxSaleableAreaInSquareMeter != null) {
            inventory.Max_Saleable_Area_in_Square_Meter__c = Decimal.valueOf(wrapper.maxSaleableAreaInSquareMeter);
        }
    
        if (wrapper.noofBathrooms != '' && wrapper.noofBathrooms != null) {
            inventory.No_of_Bathrooms__c = Decimal.valueOf(wrapper.noofBathrooms);
        }
    
        if (wrapper.parkingAllocation != '' && wrapper.parkingAllocation != null) {
            inventory.Parking_slot__c = Decimal.valueOf(wrapper.parkingAllocation);
        }
    
        if (wrapper.unitSellingPrice != '' && wrapper.unitSellingPrice != null) {
            inventory.Unit_Selling_Price__c = Decimal.valueOf(wrapper.unitSellingPrice);
        }
        if (wrapper.classification != '' && wrapper.classification != null) {
            inventory.Classification__c = wrapper.classification;
        }
    
        if (wrapper.currencyType != '' && wrapper.currencyType != null) {
            inventory.Currency__c = 'AED';
        }
    
        if (wrapper.inventoryStatus != '' && wrapper.inventoryStatus != null) {
            inventory.Inventory_Status__c = wrapper.inventoryStatus;
        }
    
        if (wrapper.noOfBedrooms != '' && wrapper.noOfBedrooms != null) {
            inventory.No_of_Bedrooms__c = wrapper.noOfBedrooms;
        }
    
        if (wrapper.isJV != '' && wrapper.isJV != null) {
            inventory.is_JV__c = Boolean.valueOf(wrapper.isJV);
        }
    
        if (wrapper.genericInventory != '' && wrapper.genericInventory != null) {
            inventory.Generic_Inventory__c = Boolean.valueOf(wrapper.genericInventory);
        }
    
        if (wrapper.typology != '' && wrapper.typology != null) {
            inventory.Topology__c = wrapper.typology;
        }
    
        if (wrapper.type != '' && wrapper.type != null) {
            inventory.Type__c = wrapper.type;
        }
    
        if (wrapper.unitType != '' && wrapper.unitType != null) {
            inventory.Unit_Type__c = wrapper.unitType;
        }
    
        if (wrapper.permittedUsage != '' && wrapper.permittedUsage != null) {
            inventory.Usage_Type__c = wrapper.permittedUsage;
        }
    
        if (wrapper.wingClassification != '' && wrapper.wingClassification != null) {
            inventory.Wing_Classification__c = wrapper.wingClassification;
        }
    
        if (wrapper.bankName != '' && wrapper.bankName != null) {
            inventory.Bank_Name__c = wrapper.bankName;
        }
    
        if (wrapper.dEWANumber != '' && wrapper.dEWANumber != null) {
            inventory.DEWA_Number__c = wrapper.dEWANumber;
        }
    
        if (wrapper.parkingNumber != '' && wrapper.parkingNumber != null) {
            inventory.Parking_Number__c = wrapper.parkingNumber;
        }
    
        if (wrapper.roadSize != '' && wrapper.roadSize != null) {
            inventory.Road_Size__c = wrapper.roadSize;
        }
    
        if (wrapper.unitName != '' && wrapper.unitName != null) {
            inventory.Unit_Name__c = wrapper.unitName;
        }
    
        if (wrapper.storeNumber != '' && wrapper.storeNumber != null) {
            inventory.Store_number__c = wrapper.storeNumber;
        }
    
        if (wrapper.marketingName != '' && wrapper.marketingName != null) {
            inventory.Alias__c = wrapper.marketingName;
        }
    
        if (wrapper.furnished != '' && wrapper.furnished != null) {
            inventory.Furnished__c = wrapper.furnished;
        }
    
        if (wrapper.storage != '' && wrapper.storage != null) {
            inventory.Storage__c = wrapper.storage;
        }
    
        if (wrapper.businessType != '' && wrapper.businessType != null) {
            inventory.Business_Type__c = wrapper.businessType;
        }
    
        if (wrapper.unitCategory != '' && wrapper.unitCategory != null) {
            inventory.Unit_Category__c = wrapper.unitCategory;
        }
    
        if (wrapper.doorPosition != '' && wrapper.doorPosition != null) {
            inventory.Unit_Position__c = wrapper.doorPosition;
        }

        system.debug('wrapper.recordID===>'+wrapper.recordID);
        system.debug('inv.Id===>'+inv.Id);
        if (wrapper.recordID != '' && wrapper.recordID != null) {
            inventory.Id = wrapper.recordID;
        } else if(inv.Id != null && operation == 'Update') {
            inventory.Id = inv.Id;
        }
    
        if ((wrapper.unitCode != '' && wrapper.unitCode != null) && operation == 'Insert') {
            inventory.Unit_Code__c = wrapper.unitCode;
        }
    
        if (wrapper.floorPlan1Size != '' && wrapper.floorPlan1Size != null) {
            inventory.Floor_Plan_1_Size__c = wrapper.floorPlan1Size;
        }
    
        if (wrapper.floorPlan2Size != '' && wrapper.floorPlan2Size != null) {
            inventory.Floor_Plan_2_size__c = wrapper.floorPlan2Size;
        }
    
        if (wrapper.floorPlan3Size != '' && wrapper.floorPlan3Size != null) {
            inventory.Floor_Plan_3_Size__c = wrapper.floorPlan3Size;
        }
    
        if (wrapper.floorPlan4Size != '' && wrapper.floorPlan4Size != null) {
            inventory.Floor_Plan_4_Size__c = wrapper.floorPlan4Size;
        }
    
        if (wrapper.guestRoom != '' && wrapper.guestRoom != null) {
            inventory.Guest_Room__c = wrapper.guestRoom;
        }
    
        if (wrapper.laundryRoom != '' && wrapper.laundryRoom != null) {
            inventory.Laundry_Room__c = wrapper.laundryRoom;
        }
    
        if (wrapper.leaseHoldProperty != '' && wrapper.leaseHoldProperty != null) {
            inventory.Lease_Hold_Property__c = wrapper.leaseHoldProperty;
        }
    
        if (wrapper.maidSRoom != '' && wrapper.maidSRoom != null) {
            inventory.Maid_s_Room__c = wrapper.maidSRoom;
        }
    
        if (wrapper.plotPlanSize != '' && wrapper.plotPlanSize != null) {
            inventory.Plot_Plan_Size__c = wrapper.plotPlanSize;
        }
    
        if (wrapper.plotSharingArea != '' && wrapper.plotSharingArea != null) {
            inventory.Plot_Sharing_Area__c = wrapper.plotSharingArea;
        }
    
        if (wrapper.dEWAPremiseNumber != '' && wrapper.dEWAPremiseNumber != null) {
            inventory.Premise_Number__c = wrapper.dEWAPremiseNumber;
        }
    
        if (wrapper.saleType != '' && wrapper.saleType != null) {
            inventory.Sale_Type__c = wrapper.saleType;
        }
    
        if (wrapper.salesExecutiveText != '' && wrapper.salesExecutiveText != null) {
            inventory.Sales_Executive_Text__c = wrapper.salesExecutiveText;
        }
    
        if (wrapper.studyRoom != '' && wrapper.studyRoom != null) {
            inventory.Study_Room__c = wrapper.studyRoom;
        }
    
        if (wrapper.unitPlanName != '' && wrapper.unitPlanName != null) {
            inventory.Unit_Plan_Name__c = wrapper.unitPlanName;
        }
    
        if (wrapper.unitPlanSize != '' && wrapper.unitPlanSize != null) {
            inventory.Unit_Plan_Size__c = wrapper.unitPlanSize;
        }
    
        if (wrapper.doorView != '' && wrapper.doorView != null) {
            inventory.Unit_View__c = wrapper.doorView;
        }
    
        if (wrapper.apartmentType != '' && wrapper.apartmentType != null) {
            inventory.Apartment_Type__c = wrapper.apartmentType;
        }
    
        if (wrapper.floorPlan != '' && wrapper.floorPlan != null) {
            inventory.Floor_Plan__c = wrapper.floorPlan;
        }
    
        if (wrapper.floorPlan1URL != '' && wrapper.floorPlan1URL != null) {
            inventory.Floor_Plan_1_URL__c = wrapper.floorPlan1URL;
        }
    
        if (wrapper.floorPlan2URL != '' && wrapper.floorPlan2URL != null) {
            inventory.Floor_Plan_2_URL__c = wrapper.floorPlan2URL;
        }
    
        if (wrapper.floorPlan3URL != '' && wrapper.floorPlan3URL != null) {
            inventory.Floor_Plan_3_URL__c = wrapper.floorPlan3URL;
        }
    
        if (wrapper.floorPlan4URL != '' && wrapper.floorPlan4URL != null) {
            inventory.Floor_Plan_4_URL__c = wrapper.floorPlan4URL;
        }
    
        if (wrapper.imageURL != '' && wrapper.imageURL != null) {
            inventory.Image_URL__c = wrapper.imageURL;
        }
    
        if (wrapper.plotPlan != '' && wrapper.plotPlan != null) {
            inventory.Plot_Plan__c = wrapper.plotPlan;
        }
    
        if (wrapper.unitPlan != '' && wrapper.unitPlan != null) {
            inventory.Unit_Plan__c = wrapper.unitPlan;
        }
    
        if (wrapper.unitPlanURL != '' && wrapper.unitPlanURL != null) {
            inventory.Unit_Plan_URL__c = wrapper.unitPlanURL;
        }
    
        return inventory;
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
    public static InventoryUpsertResponse  upsertInventories(String jsonData ,String recordIds, String operation){
        system.debug('jsonData...'+jsonData);
        
        try{
            InventoriesWrapper wrapper= (InventoriesWrapper) JSON.deserialize(jsonData, InventoriesWrapper.class);
            
            List<String> floorNameList= new List<String>();
            List<String> brokernameList=new List<String>();
            List<String> salesusernameList=new List<String>();
            Set<Id> ids = new Set<Id>();
            Set<String> unitCodes = new Set<String>();
            for(InventoryWrapper iw: wrapper.inventories){
                if(!String.isblank(iw.floorName)){
                    floorNameList.add(iw.floorName);
                    brokernameList.add(iw.BrokerName);
                    salesusernameList.add(iw.salesperson);
                }
                System.debug('iw.unitCode===>'+ iw.unitCode);
                ids.add(iw.recordID);
                unitCodes.add(iw.unitCode);
            }
            System.debug('unitCodes===>'+ unitCodes);
            System.debug('ids===>'+ ids);
            List<Inventory__c> invList = [SELECT Classification__c, Currency__c, Inventory_Status__c, No_of_Bedrooms__c, is_JV__c, Generic_Inventory__c, 
                                        Topology__c, Type__c, Unit_Type__c, Usage_Type__c, Wing_Classification__c, Bank_Name__c, DEWA_Number__c, Parking_Number__c, Road_Size__c, 
                                        Unit_Name__c, Store_number__c, Alias__c, Furnished__c, Storage__c, Business_Type__c, Unit_Category__c, Unit_Position__c, Unit_Code__c, 
                                        Bank_Account_Name__c, Bank_Branch__c, Floor_Plan_1_Size__c, Floor_Plan_2_size__c, Floor_Plan_3_Size__c, Floor_Plan_4_Size__c, 
                                        Guest_Room__c, Laundry_Room__c, Lease_Hold_Property__c, Maid_s_Room__c, Plot_Plan_Size__c, Plot_Sharing_Area__c, Premise_Number__c, 
                                        Sale_Type__c, Sales_Executive_Text__c, Study_Room__c, Unit_Plan_Name__c, Unit_Plan_Size__c, Unit_View__c, Apartment_Type__c, Account_IBAN__c, 
                                        Bank_Account_Number__c, Swift_Code__c, Floor_Plan__c, Floor_Plan_1_URL__c, Floor_Plan_2_URL__c, Floor_Plan_3_URL__c, Floor_Plan_4_URL__c, 
                                        Image_URL__c, Plot_Plan__c, Unit_Plan__c, Unit_Plan_URL__c, Broker_Name__c, User__c FROM Inventory__c WHERE Id IN: ids OR Unit_Code__c IN: unitCodes];
            System.debug('invList ==>'+ invList);
            Map<Id,Inventory__c> invMap = new Map<Id,Inventory__c>();
            Map<String,Inventory__c> unitCodeMap = new Map<String,Inventory__c>();
            for(Inventory__c iv : invList){
                invMap.put(iv.Id, iv);
                unitCodeMap.put(iv.Unit_Code__c, iv);
            }
            System.debug('unitCodeMap ==>'+ unitCodeMap);
            Map<String,String> floorNameToIdMap= getFloorIds(floorNameList, recordIds);
            Map<String,String> salesusernameToIdMap= getsalesuserIds(salesusernameList);
            Map<String,String> brokerCodeToIdMap= getbrokerIds(brokernameList);
            system.debug('hh'+salesusernameToIdMap);
            List< Building__c> building= [SELECT Id,Name,Building_Code__c,Project__c FROM Building__c WHERE Id =:recordIds];
            for(InventoryWrapper iw: wrapper.inventories){
                if(!String.isblank(iw.floorName)){
                    iw.floorId=  floorNameToIdMap.get(iw.floorName==NULL ? '' : iw.floorName);
                    iw.buildingId=  recordIds;//ldNameToIdMap.get(iw.buildName==NULL?'': iw.buildName);
                    iw.projectId= building[0].Project__c; //projectCodeToIdMap.get(iw.Projectname==null?'':iw.Projectname);
                    iw.Brokerid=brokerCodeToIdMap.get(iw.BrokerName==null ? '' : iw.BrokerName);
                    iw.salespersonid=salesusernameToIdMap.get(iw.salesperson==null ? '' : iw.salesperson);
                }
            }
            system.debug(wrapper.inventories);
            
            List<Inventory__c> inventoriesList= new List<Inventory__c>();
            
            for(InventoryWrapper iw: wrapper.inventories){
                
                    Inventory__c inv= new Inventory__c();
                    
                    if(operation == 'Insert'){
                        if(!String.isblank(iw.floorName)){
                    inv = mapFieldsForUpdate(iw, inv, operation);
                    inv.Building__c= iw.buildingId;
                    inv.Floor__c = iw.floorId;
                    inv.Project__c = iw.projectId;
                    inv.Broker_Name__c = iw.Brokerid;
                    inv.User__c = iw.salespersonid;
                        }
                    }
                    else if(operation == 'Update'){
                        System.debug('unitCodeMap ==>'+ unitCodeMap);
                        System.debug('invMap ==>'+ invMap);
                        System.debug('iw.unitCode ==>'+ iw.unitCode);
                        System.debug('iw.recordID ==>'+ iw.recordID);
                        Inventory__c ivRec;
                        if(String.isNotBlank(iw.recordID)) {
                            ivRec = invMap.get(iw.recordID);
                        } else {
                            ivRec = unitCodeMap.get(iw.unitCode);
                        }
                        System.debug('ivRec ==>'+ ivRec);
                        inv = mapFieldsForUpdate(iw, ivRec, operation);
                        if(iw.floorId!=null){
                            inv.Floor__c = iw.floorId;
                        }
                        if(iw.Brokerid != null){
                        inv.Broker_Name__c = iw.Brokerid;
                         }
                         if(iw.salespersonid != null){
                        inv.User__c = iw.salespersonid;
                         }
                    }
                    inventoriesList.add(inv);
                    system.debug(inventoriesList);
            }

            Database.UpsertResult[] result= Database.Upsert(inventoriesList,false);
            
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
                    
                    frw.unitCode = wrapper.inventories[i].unitCode; //Adarsh | For showing Unit Code in error response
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