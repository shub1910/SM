import { LightningElement,api,track,wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getInventoryAllocationRecords from '@salesforce/apex/AllocateInventoryController.getInventoryAllocationRecords';
import deleteInventoryAllocationRecords from '@salesforce/apex/AllocateInventoryController.deleteInventoryAllocationRecords';
import updateCheckboxesOnInventory from '@salesforce/apex/AllocateInventoryController.updateCheckboxesOnInventory';
export default class InventoryAllocationPopup extends LightningElement {

    @track columnDetails = [{'name': 'Name' , 'css': 'inventoryTable shortWidth'},
                            {'name': 'User' , 'css': 'inventoryTable shortWidth'},
                            {'name': 'Sharing Type' , 'css': 'inventoryTable shortWidth'},
                            {'name': 'Delete' , 'css': 'inventoryTable shortWidth'},
                            ];

    @api getInventoryId = '';
    @track inventoryAllocationRecords = [];
    showNoRecords= false;
    showRecords= false;
    @track genericAllocation = false;
    @track publishAllocation = false;
    publishValue;
    genericValue;

    hidePopup(){
        this.dispatchEvent(new CustomEvent('hidepopup',{detail : false}));
    }

    SavePopup(){
        console.log('getInventoryId > ',this.getInventoryId);
        updateCheckboxesOnInventory({'invId' : this.getInventoryId,'generic':this.genericValue,'publish' :this.publishValue})
        .then((result) => {
            if(result == 'success'){
                console.log('success > ',result);
                this.showToastAlert('success','Inventory Updated.');
                this.dispatchEvent(new CustomEvent('hidepopup',{detail : false}));
            }
            else if(result.includes('No Inventory Allocation')){
                this.showToastAlert('error','There is already exist an Inventory Allocation of type Owner Sharing');
                this.dispatchEvent(new CustomEvent('hidepopup',{detail : false}));
            }
            else if(result = 'no change'){
                this.showToastAlert('error','There is nothing to be saved.');
                this.dispatchEvent(new CustomEvent('hidepopup',{detail : false}));
            }
            else{
                this.showToastAlert('error','Error while updating Inventory : '+result);
                this.dispatchEvent(new CustomEvent('hidepopup',{detail : false}));
            }
        });
        this.getIaData();
        
    }

    connectedCallback(){
        console.log('getInventoryId ',this.getInventoryId);
        this.getIaData();
    }

    handleDelete(event){
        console.log('inv id ',event.currentTarget.dataset.id);
        deleteInventoryAllocationRecords({'invId' : event.currentTarget.dataset.id})
        .then((result) => {
            if(result == 'success'){
                this.showToastAlert('success','Inventory Allocation record is deleted.');
                this.getIaData();
            }
        });
    }

    publishAllocationHandler(event){
        this.publishValue = event.target.checked;

    }

    genericAllocationHandler(event){
        this.genericValue = event.target.checked;
    }

    showToastAlert(type, msg){
        const evt = new ShowToastEvent({
            message: msg,
            variant: type
          });
          this.dispatchEvent(evt);
    }

    getIaData(){
        getInventoryAllocationRecords({'invId' : this.getInventoryId})
        .then((result) => {
            console.log('result > ',JSON.stringify(result));
            if(result != null){
                this.inventoryAllocationRecords = [];
                this.showRecords= true;
                this.inventoryAllocationRecords = result;
                this.inventoryAllocationRecords.forEach(element => {
                    this.publishAllocation = element.publishToAll;
                    this.genericAllocation = element.genericInventory;
                });
            }
            else if(result == null){
                this.showNoRecords = true;
                this.showRecords = false;
            }
        });
    }
}