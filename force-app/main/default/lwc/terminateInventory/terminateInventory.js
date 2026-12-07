import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';
import cloneInventoryRecord from '@salesforce/apex/TerminateInventoryController.cloneInventory';
import INVENTORY_ from '@salesforce/schema/Inventory__c';
import INVENTORY_NAME_ from '@salesforce/schema/Inventory__c.Name';
import PROJECT_ from '@salesforce/schema/Inventory__c.Project__c';
import PROJECT_COUNTRY_ from '@salesforce/schema/Inventory__c.Project_Country__c';
import BUILDING_ from '@salesforce/schema/Inventory__c.Building__c';
import FLOOR_ from '@salesforce/schema/Inventory__c.Floor__c';
import USER_ from '@salesforce/schema/Inventory__c.User__c';
import UNIT_VIEW_ from '@salesforce/schema/Inventory__c.Unit_View__c';
import GENERIC_INVENTORY_ from '@salesforce/schema/Inventory__c.Generic_Inventory__c';
import BUSINESS_TYPE_ from '@salesforce/schema/Inventory__c.Business_Type__c';
import UNIT_CATEGORY_ from '@salesforce/schema/Inventory__c.Unit_Category__c';
import GROSS_AREA_ from '@salesforce/schema/Inventory__c.Gross_Area__c';
import UNIT_NAME_ from '@salesforce/schema/Inventory__c.Unit_Name__c';
import UNIT_CODE_ from '@salesforce/schema/Inventory__c.Unit_Code__c';
import INVENTORY_STATUS_ from '@salesforce/schema/Inventory__c.Inventory_Status__c';
//import EVENT_ from '@salesforce/schema/Inventory__c.Event__c';
import ROAD_SIZE_ from '@salesforce/schema/Inventory__c.Road_Size__c';
import UNIT_POSITION_ from '@salesforce/schema/Inventory__c.Unit_Position__c';
import SALES_EXECUTIVE_ from '@salesforce/schema/Inventory__c.Sales_Executive__c';
import START_DATE_ from '@salesforce/schema/Inventory__c.Start_Date__c';
import END_DATE_ from '@salesforce/schema/Inventory__c.End_Date__c';
import UNIT_TYPE_ from '@salesforce/schema/Inventory__c.Unit_Type__c';
import BEDROOMS_ from '@salesforce/schema/Inventory__c.No_of_Bedrooms__c';
import BATHROOMS_ from '@salesforce/schema/Inventory__c.No_of_Bathrooms__c';
import LAUNDRY_ROOM_ from '@salesforce/schema/Inventory__c.Laundry_Room__c';
import MAID_ROOM_ from '@salesforce/schema/Inventory__c.Maid_s_Room__c';
import PARKING_SLOT_ from '@salesforce/schema/Inventory__c.Parking_slot__c';
import FURNISHED_ from '@salesforce/schema/Inventory__c.Furnished__c';
import GUEST_ROOM_ from '@salesforce/schema/Inventory__c.Guest_Room__c';
import USAGE_TYPE_ from '@salesforce/schema/Inventory__c.Usage_Type__c';
import STORAGE_ from '@salesforce/schema/Inventory__c.Storage__c';
//import APARTMENT_TYPE_ from '@salesforce/schema/Inventory__c.Apartment_Type__c';// Chnages made by Arundhati on 30-sep-2024 Apartment type field name is changed to Topology and made it as picklist field and changed refrence in code as well
import TOPOLOGY_ from '@salesforce/schema/Inventory__c.Topology__c';// Chnages made by Arundhati on 30-sep-2024 Apartment type field name is changed to Topology and made it as picklist field and changed refrence in code as well
import AREA_SQFT_ from '@salesforce/schema/Inventory__c.Area_sqft__c';
import AREA_SQMT_ from '@salesforce/schema/Inventory__c.Area_sqmt1__c';
import FAR_AREA_IN_SQUARE_FEET_ from '@salesforce/schema/Inventory__c.FAR_Area_in_Square_Feet__c';
import FAR_AREA_IN_SQUARE_METER_ from '@salesforce/schema/Inventory__c.FAR_Area_in_Square_Meter__c';
import FLOOR_PLAN_FORMULA_ from '@salesforce/schema/Inventory__c.Floor_Plan_Formula__c';
import MAX_PERMISABLE_AREA_IN_SQUARE_FEET_ from '@salesforce/schema/Inventory__c.Max_Permisable_Area_in_Square_Feet__c';
import MAX_PERMISABLE_AREA_IN_SQUARE_METER_ from '@salesforce/schema/Inventory__c.Max_Permisable_Area_in_Square_Meter__c';
import MAX_SALEABLE_AREA_IN_SQUARE_FEET_ from '@salesforce/schema/Inventory__c.Max_Saleable_Area_in_Square_Feet__c';
import MAX_SALEABLE_AREA_IN_SQUARE_METER_ from '@salesforce/schema/Inventory__c.Max_Saleable_Area_in_Square_Meter__c';
import PLOT_AREA_IN_SQUARE_FEET_ from '@salesforce/schema/Inventory__c.Plot_Area_in_Square_Feet__c';
//import PLOT_AREA_IN_SQUARE_METER_ from '@salesforce/schema/Inventory__c.Plot_Area_in_Square_Meter__c';
//import PLOT_PLAN_ from '@salesforce/schema/Inventory__c.Plot_Plan__c';
import TERRACE_AREA_ from '@salesforce/schema/Inventory__c.Terrace_Area__c';
import TERRACE_AREA_SQMT_ from '@salesforce/schema/Inventory__c.Terrace_Area_Sqmt__c';
import TOKEN_AMOUNT_ from '@salesforce/schema/Inventory__c.Token_Amount_Number__c';
import UNIT_PLAN_FORMULA_ from '@salesforce/schema/Inventory__c.Unit_Plan_Formula__c';
import UNIT_PRICE_ from '@salesforce/schema/Inventory__c.Unit_Price_Number__c';
import SALEABLE_AREA_IN_SQUARE_FEET_ from '@salesforce/schema/Inventory__c.Saleable_Area_sq_ft__c';
import SALEABLE_AREA_IN_SQUARE_METER_ from '@salesforce/schema/Inventory__c.Saleable_Area_sqmt__c';
import PREMISE_NUMBER_ from '@salesforce/schema/Inventory__c.Premise_Number__c';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class TerminateInventory extends NavigationMixin(LightningElement) {
    @api recordId;
    @api fieldString;
    
    newStartDate;
    newEndDateValue;
    newInventoryRecordId;

    inventoryName = INVENTORY_NAME_;
    project = PROJECT_;
    projectCountry = PROJECT_COUNTRY_;
    building = BUILDING_;
    floor = FLOOR_;
    user = USER_;
    unitView = UNIT_VIEW_;
    genericInventory = GENERIC_INVENTORY_;
    businessType = BUSINESS_TYPE_;
    unitCategory = UNIT_CATEGORY_;
    grossArea = GROSS_AREA_;
    unitName = UNIT_NAME_;
    unitCode = UNIT_CODE_;
    inventoryStatus = INVENTORY_STATUS_;
    //event = EVENT_;
    roadSize = ROAD_SIZE_;
    unitPosition = UNIT_POSITION_;
    salesExecutive = SALES_EXECUTIVE_;
    startDate = START_DATE_;
    endDate = END_DATE_;
    unitType = UNIT_TYPE_;
    bedrooms = BEDROOMS_;
    bathrooms = BATHROOMS_;
    laundry = LAUNDRY_ROOM_;
    maidRoom = MAID_ROOM_;
    parkingSlot = PARKING_SLOT_;
    furnished = FURNISHED_;
    guestRoom = GUEST_ROOM_;
    usageType = USAGE_TYPE_;
    storage = STORAGE_;
    apartmentType = TOPOLOGY_;// Chnages made by Arundhati on 30-sep-2024 Apartment type field name is changed to Topology and made it as picklist field and changed refrence in code as well
    areaSQFT = AREA_SQFT_;
    areaSQMT = AREA_SQMT_;
    farAreaSQFT = FAR_AREA_IN_SQUARE_FEET_;
    farAreaSQMT = FAR_AREA_IN_SQUARE_METER_;
    floorPlanFormula = FLOOR_PLAN_FORMULA_;
    maxPermisableAreaSQFT = MAX_PERMISABLE_AREA_IN_SQUARE_FEET_;
    maxPermisableAreaSQMT = MAX_PERMISABLE_AREA_IN_SQUARE_METER_;
    maxSaleableAreaSQFT = MAX_SALEABLE_AREA_IN_SQUARE_FEET_;
    maxSaleableAreaSQMT = MAX_SALEABLE_AREA_IN_SQUARE_METER_;
    plotAreaSQFT = PLOT_AREA_IN_SQUARE_FEET_;
    //plotAreaSQMT = PLOT_AREA_IN_SQUARE_METER_;
    //plotPlan = PLOT_PLAN_;
    terraceAreaSQFT = TERRACE_AREA_;
    terraceAreaSQMT = TERRACE_AREA_SQMT_;
    tokenAmount = TOKEN_AMOUNT_;
    unitPlanFormula = UNIT_PLAN_FORMULA_;
    unitPrice = UNIT_PRICE_;
    saleableAreaSQFT = SALEABLE_AREA_IN_SQUARE_FEET_;
    saleableAreaSQMT = SALEABLE_AREA_IN_SQUARE_METER_;
    premiseNumber = PREMISE_NUMBER_;

    handleOnLoad(){
        debugger;
        if(this.template.querySelector('.inventoryStatusValue').value == 'End Dated'){
            this.showToastAlert('error', 'Inventory is already End Dated.');
            this.dispatchEvent(new CloseActionScreenEvent());
        }
        console.log(this.template.querySelector('.endDateValue').value);
        if(this.template.querySelector('.endDateValue').value === null){
            var date = new Date();
            date.setDate(date.getDate() + 1);
            this.newStartDate = date.toISOString().split('T')[0];
            console.log('newStartDate IF ::::: '+ this.newStartDate);
            this.template.querySelector('.startDateValue').value = this.newStartDate;
            this.template.querySelector('.endDateValue').value = '';
        } else {
            var date = new Date(this.template.querySelector('.endDateValue').value); //.addDays(1);
            date.setDate(date.getDate() + 1);
            this.newStartDate = date.toISOString().split('T')[0];
            console.log('newStartDate ELSE::::: '+ this.newStartDate);
            this.template.querySelector('.startDateValue').value = this.newStartDate;
            this.template.querySelector('.endDateValue').value = '';
        }
    }

    renderedCallback(){
        console.log('fields inside renderedCallback ::::: '+ this.template.querySelector('.startDateValue'));
    }

    handleSubmit(event){
        debugger;
        console.log('::::: inside handleSubmit ::::: ');
        event.preventDefault();
        const inputFields = this.template.querySelectorAll(
            'lightning-input-field'
        );

        console.log('::::: inside handleSubmit ::::: line no 14 ');
        const fields = event.detail.fields;
        console.log('::::: inside handleSubmit ::::: line no 17 ');
        
        //this.template.querySelector('lightning-record-form').submit(fields);
        console.log('fields ::::: '+ this.template.querySelector('lightning-record-edit-form'));
        console.log('Fields string ::::: '+ JSON.stringify(fields));
        this.fieldString = JSON.stringify(fields);

        cloneInventoryRecord({ 'oldInventoryId' : this.recordId, 'newInventoryRecordString' : this.fieldString})
            .then((result)=>{
                console.log('check result',result);
                if(result.responseMsg == 'success'){
                    console.log('result :::::'+ result);
                    this.newInventoryRecordId = result.IdOrErrorMsg;
                    this.showToastAlert('success', 'Inventory record created');
                    console.log('this.newInventoaryRecordId ::::: '+ this.newInventoryRecordId);
                    this.navigateToRecordPage();
                    //this.dispatchEvent(new CloseActionScreenEvent());
                } else{
                    console.log('error > ',result);
                    this.showToastAlert('error', 'Inventory update failed');
                }
            }
            ).catch((error)=>{
                console.log('error from ',error);
                this.showToastAlert('error', 'Inventory update failed');
            });
    }

    navigateToRecordPage() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.newInventoryRecordId,
                objectApiName: 'Inventory__c',
                actionName: 'view'
            }
        });
    }

    showToastAlert(type, msg){
        const evt = new ShowToastEvent({
            message: msg,
            variant: type,
          });
          this.dispatchEvent(evt);
    }
}