import { LightningElement, track, wire } from 'lwc';
import getCommissionDetails from '@salesforce/apex/CommissionDetailController.getCommissionDetails';
import getCustomerUnits from '@salesforce/apex/CommissionDetailController.getCustomerUnits';
import getAgencies from '@salesforce/apex/CommissionDetailController.getAgencies';
import getSalesBookings from '@salesforce/apex/CommissionDetailController.getSalesBookings';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import COMMISSION_DETAIL_OBJECT from '@salesforce/schema/Commission_Detail__c';
import STATUS_FIELD from '@salesforce/schema/Commission_Detail__c.Status__c';

export default class CommissionDetailList extends LightningElement {
    @track cdName = '';
    @track brokerName = '';
    @track status = '';
    @track reservationDate;
    @track unit = '';
    @track unitSearch = '';
    @track unitOptions = [];
    @track agency = '';
    @track agencySearch = '';
    @track agencyOptions = [];
    @track salesBooking = '';
    @track sbSearch = '';
    @track sbOptions = [];
    @track statusOptions = [];
    @track records = [];
    @track allRecords = [];
    @track noData = false;
    isLoading=false;

    columns = [
        {
            label: 'Customer Unit',
            fieldName: 'customerUnitLink',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'customerUnitName' },
                target: '_blank'
            }
        },
        {
            label: 'Sales Booking',
            fieldName: 'salesBookingLink',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'salesBookingName' },
                target: '_blank'
            }
        },
        { label: 'Reservation Date', fieldName: 'Deal_Submission_Date__c', type: 'date' },
        {
            label: 'Name',
            fieldName: 'cdLink',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'cdName' },
                target: '_blank'
            }
        },
        { label: 'Broker Name', fieldName: 'Broker_Name__c' },
        { label: 'Is Broker Sale', fieldName: 'Is_Broker_Sale__c' },
        {
            label: 'Agency',
            fieldName: 'agencyLink',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'agencyName' },
                target: '_blank'
            }
        },
        { label: 'Status', fieldName: 'Status__c' }
        
    ];

    @wire(getObjectInfo, { objectApiName: COMMISSION_DETAIL_OBJECT })
    objectInfo;

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: STATUS_FIELD })
    wiredPicklistValues({ data }) {
        if (data) {
            this.statusOptions = data.values;
            console.log('status options: ',JSON.stringify(this.statusOptions));
        }
    }

    handleFilterChange(event) {
        const field = event.target.dataset.id;
        this[field] = event.target.value;
    }

    handleUnitSearch(event) {
        // debugger;
        this.unitSearch = event.target.value;
        if (this.unitSearch.length > 1) {
            getCustomerUnits({ searchKey: this.unitSearch })
                .then(result => {
                    // this.unitOptions = result.map(u => ({ label: u.Name, value: u.Id }));
                    this.unitOptions= [...new Set(result.map(record => record.Name))];
                })
                .catch(error => {
                    console.error('Error fetching units:', error);
                });
        } else {
            this.unit='';
            this.unitOptions = [];
        }
    }
    handleAgencySearch(event) {
        this.agencySearch = event.target.value;
        if (this.agencySearch.length > 1) {
            getAgencies({ searchKey: this.agencySearch })
                .then(result => {
                    this.agencyOptions = result.map(u => ({ label: u.Name, value: u.Id }));
                })
                .catch(error => {
                    console.error('Error fetching agencies:', error);
                });
        } else {
            this.agency='';
            this.agencyOptions = [];
        }
    }
    handleSBSearch(event) {
        this.sbSearch = event.target.value;
        if (this.sbSearch.length > 1) {
            getSalesBookings({ searchKey: this.sbSearch })
                .then(result => {
                    this.sbOptions = result.map(u => ({ label: u.Name, value: u.Id }));
                })
                .catch(error => {
                    console.error('Error fetching agencies:', error);
                });
        } else {
            this.salesBooking='';
            this.sbOptions = [];
        }
    }

    handleUnitSelect(event) {
        this.unit = event.target.dataset.value;
        this.unitSearch = this.unit ? this.unit : '';
        this.unitOptions = [];
    }
    handleAgencySelect(event) {
        this.agency = event.target.dataset.label;
        this.agencySearch = this.agency ? this.agency : '';
        this.agencyOptions = [];
    }
    handleSBSelect(event) {
        this.salesBooking = event.target.dataset.label;
        this.sbSearch = this.salesBooking ? this.salesBooking : '';
        this.sbOptions = [];
    }

    applyFilters() {
        if(this.salesBooking =='' && this.sbSearch !=''){
            this.salesBooking =this.sbSearch;
        }
        if(this.agency =='' && this.agencySearch !=''){
            this.agency =this.agencySearch;
        }
        if(this.unit =='' && this.unitSearch !=''){
            this.unit =this.unitSearch;
        }
        this.isLoading=true;
        getCommissionDetails({cdName: this.cdName, brokerName: this.brokerName, status: this.status, 
            unitName: this.unit, agencyName: this.agency, sbName: this.salesBooking, 
            reservationDate: this.reservationDate })
            .then(result => {
                // this.records = result;
                this.records = result.map(row => {
                    return {
                        ...row,
                        cdName: row.Name,
                        cdLink : '/'+row.Id,
                        Deal_Submission_Date__c: row.Sales_Booking__r?.Deal_Submission_Date__c,
                        customerUnitName: row.Customer_Unit__r?.Name,
                        customerUnitLink: row.Customer_Unit__c ? '/' + row.Customer_Unit__c : null,
                        agencyName: row.Agency__r?.Name, // Assuming it's an actual record lookup
                        agencyLink: row.Agency__c ? '/' + row.Agency__c : null,
                        salesBookingName: row.Sales_Booking__r?.Name,
                        salesBookingLink: row.Sales_Booking__c ?  '/' + row.Sales_Booking__c : null
                    };
                });
                this.noData = result.length === 0;
                this.isLoading=false;
            })
            .catch(error => {
                console.error('Error fetching data:', error);
                this.noData = true;
                this.isLoading=false;
            });
    }
    clearFilters(){
        this.cdName = '';
        this.brokerName = '';
        this.status = '';
        this.reservationDate = null;
        this.unit = '';
        this.unitSearch='';
        this.agency='';
        this.agencySearch='';
        this.salesBooking='';
        this.sbSearch='';
        this.applyFilters();
    }

    connectedCallback() {
        this.applyFilters();
    }
    handleBlur(){
        setTimeout(() => {
            this.unitOptions=[];
            this.sbOptions=[];
            this.agencyOptions=[];
        }, 200);
    }
}