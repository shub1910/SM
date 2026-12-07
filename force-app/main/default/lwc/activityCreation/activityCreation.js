import { LightningElement, wire, track, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import USER_ID from '@salesforce/user/Id';
import LightningAlert from 'lightning/alert';

import OBJECT_API from '@salesforce/schema/Work_Log_Activity__c';
import DESIGNATION_FIELD from '@salesforce/schema/Work_Log_Activity__c.Designation__c';
import MODE_FIELD from '@salesforce/schema/Work_Log_Activity__c.Mode_of_Meeting__c';
import STATUS_FIELD from '@salesforce/schema/Work_Log_Activity__c.Activity_Status__c';
import TYPE_FIELD from '@salesforce/schema/Work_Log_Activity__c.Activity_Type__c';

import getAgencyById from '@salesforce/apex/PerformanceActivityController.getAgencyById';
import createRecord from '@salesforce/apex/PerformanceActivityController.createRecord';
import validateAndDeleteFile from '@salesforce/apex/PerformanceActivityController.validateAndDeleteFile';
import deleteContentDocument from '@salesforce/apex/PerformanceActivityController.deleteContentDocument';
import updateComments from '@salesforce/apex/PerformanceActivityController.updateComments';
import linkFilesToRecord from '@salesforce/apex/PerformanceActivityController.linkFilesToRecord';
import getMeetingPastDaysLimit from '@salesforce/apex/PerformanceActivityController.getMeetingPastDaysLimit';
import getRestrictedActivityConfig from '@salesforce/apex/PerformanceActivityController.getRestrictedActivityConfig';

import checkUserAccess from '@salesforce/apex/PerformanceActivityController.hasAccess';

import searchAgencies from '@salesforce/apex/PerformanceActivityController.searchAgencies';
import searchProjects from '@salesforce/apex/PerformanceActivityController.searchProjects';

import getUserContext from '@salesforce/apex/PerformanceActivityController.getUserContext';
import COUNTRY_FIELD from '@salesforce/schema/Work_Log_Activity__c.Country__c';

export default class ActivityCreation extends NavigationMixin(LightningElement) {

    @api recordId;
    @api objectApiName;

    userId = USER_ID;

    subject = '';
    agencySearchKey = '';
    projectSearchKey = '';
    agencyIfNotAny = '';
    selectedAgencyId = null;

    personYouMet = '';
    designation = '';
    email = '';
    modeOfMeeting = '';
    meetingStart;
    meetingEnd;
    activityStatus = '';
    activityType = '';
    attendants;
    FutureProjects = '';
    remarks = '';
    pastDaysLimit = 4;

    restrictedProfiles = [];
    restrictedCategories = [];
    restrictedActivityTypes = [];
    restrictedDepartments = [];

    comments = '';
    fileUploaded = false;

    isAgencySelectedFromLookup = false;
    recordIdCreated;

    isPropertyConsultantIndirect = false;
    showPhotoRequiredError = false;

    hasAccess = false;
    accessChecked = false;

    MAX_FILE_SIZE = 3 * 1024 * 1024;
    MAX_DOCUMENTS = 3;
    MAX_PHOTOS = 1;

    @track uploadedDocuments = [];
    @track uploadedPhotos = [];
    @track tempUploadedDocuments = [];
    @track tempUploadedPhotos = [];

    @track filteredAgencies = [];

    @track filteredProjects = [];
    @track selectedProjects = [];

    designationOptions = [];
    modeOptions = [];
    statusOptions = [];
    typeOptions = [];
    countryOptions = [];
    country = '';

    connectedCallback() {
        Promise.all([
            checkUserAccess(),
            getUserContext(),
            getMeetingPastDaysLimit(),
            getRestrictedActivityConfig()
        ])
            .then(([accessResult, userCtx, pastDays, restrictedConfig]) => {

                this.hasAccess = accessResult;
                this.accessChecked = true;
                this.pastDaysLimit = pastDays;

                this.restrictedProfiles = restrictedConfig.profiles || [];
                this.restrictedCategories = restrictedConfig.categories || [];
                this.restrictedDepartments = restrictedConfig.departments || [];
                this.restrictedActivityTypes = restrictedConfig.activityTypes || [];

                const profileMatch = this.restrictedProfiles.includes(userCtx.profile);

                const categoryMatch =
                    this.restrictedCategories.length === 0 ||
                    this.restrictedCategories.includes(userCtx.category);

                const departmentMatch =
                    this.restrictedDepartments.length === 0 ||
                    this.restrictedDepartments.includes(userCtx.department);

                this.isPropertyConsultantIndirect =
                    profileMatch && (categoryMatch || departmentMatch);

                this.evaluateRestrictions();
                this.applyDefaultModeIfNeeded();
                this.loadAgencyFromContext();

                this.resetForm();
            })
            .catch(() => {
                this.hasAccess = false;
                this.accessChecked = true;
            });
    }

    get hasFilteredAgencies() {
        return this.filteredAgencies.length > 0;
    }

    get hasFilteredProjects() {
        return this.filteredProjects.length > 0;
    }

    get hasSelectedProjects() {
        return this.selectedProjects.length > 0;
    }

    get selectedProjectsString() {
        return this.selectedProjects.map(p => p.name).join(', ');
    }

    get isCommentsRequired() {
        return (
            this.tempUploadedPhotos.length === 0
        );
    }

    get isDesignationReady() {
        return this.designationOptions?.length > 0;
    }

    get isModeReady() {
        return this.modeOptions?.length > 0;
    }

    get isStatusReady() {
        return this.statusOptions?.length > 0;
    }

    get isTypeReady() {
        return this.typeOptions?.length > 0;
    }

    get isAgencyMeeting() {
        return this.activityType === 'Agency Meeting';
    }

    get isAgentQuery() {
        return this.activityType === 'Agent Query';
    }

    get isCalls() {
        return this.activityType === 'Calls';
    }

    get isSiteVisit() {
        return this.activityType === 'Site Visit';
    }

    get isModeRequired() {
        return this.isAgencyMeeting || this.isSiteVisit;
    }

    get isMeetingDatesRequired() {
        return this.isAgencyMeeting || this.isCalls || this.isSiteVisit;
    }

    get isRemarksRequired() {
        return this.isAgentQuery || this.isCalls;
    }

    get isProjectRequired() {
        return this.isSiteVisit && this.selectedProjects.length === 0 && !this.FutureProjects;
    }

    get isDocumentLimitReached() {
        return this.uploadedDocuments.length >= this.MAX_DOCUMENTS;
    }

    get isPhotoLimitReached() {
        return this.tempUploadedPhotos.length >= this.MAX_PHOTOS;
    }

    get isPhotoRequired() {
        return this.isPropertyConsultantIndirect && this.uploadedPhotos.length === 0;
    }

    get showMeetingDateFields() {
        return this.modeOfMeeting && this.modeOfMeeting.trim() !== '';
    }

    get isRecordActionContext() {
        return this.recordId && this.objectApiName === 'Agency__c';
    }

    formatDateTimeLocal(date) {
        const pad = (n) => n.toString().padStart(2, '0');

        return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
            + `T${pad(date.getHours())}:${pad(date.getMinutes())}`;
    }

    get maxMeetingDate() {
        return this.formatDateTimeLocal(new Date());
    }

    get minMeetingDate() {
        const d = new Date();
        d.setDate(d.getDate() - this.pastDaysLimit);
        return this.formatDateTimeLocal(d);
    }

    get showCommentsField() {
        return !this.isPropertyConsultantIndirect;
    }

    get showCountryField() {
        return this.modeOfMeeting === 'Online Meeting';
    }

    @wire(getObjectInfo, { objectApiName: OBJECT_API })
    objectInfo;

    get recordTypeId() {
        return this.objectInfo?.data?.defaultRecordTypeId;
    }

    get hasUploadedDocuments() {
        return this.tempUploadedDocuments.length > 0;
    }

    get hasUploadedPhotos() {
        return this.tempUploadedPhotos.length > 0;
    }

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: DESIGNATION_FIELD })
    wiredDesignation({ data }) {
        if (data) this.designationOptions = data.values;
    }

    defaultModeValue;

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: MODE_FIELD })
    wiredMode({ data }) {
        if (data) {
            this.modeOptions = data.values;

            const agencyOffice = data.values.find(
                opt => opt.label === 'Meeting at Agency Office'
            );

            if (agencyOffice) {
                this.defaultModeValue = agencyOffice.value;
            }

            this.applyDefaultModeIfNeeded();
        }
    }


    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: STATUS_FIELD })
    wiredStatus({ data }) {
        if (data) this.statusOptions = data.values;
    }

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: COUNTRY_FIELD })
    wiredCountry({ data }) {
        if (data) {
            this.countryOptions = data.values;

            if (!this.country) {
                const uae = data.values.find(v => v.label === 'United Arab Emirates');
                if (uae) {
                    this.country = uae.value;
                }
            }
        }
    }

    allTypeValues = [];

    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: TYPE_FIELD
    })
    wiredType({ data }) {
        if (data) {
            this.allTypeValues = data.values;

            this.evaluateRestrictions();
        }
    }

    setDefaultActivityType() {

        if (!this.typeOptions?.length) return;

        const agencyMeeting = this.typeOptions.find(
            opt => opt.label === 'Agency Meeting'
        );

        this.activityType = agencyMeeting
            ? agencyMeeting.value
            : this.typeOptions[0].value;
    }

    evaluateRestrictions() {

        if (!this.allTypeValues.length) return;

        this.typeOptions = this.allTypeValues;

        if (
            this.isPropertyConsultantIndirect &&
            this.restrictedActivityTypes.length
        ) {
            const cleaned = this.restrictedActivityTypes.map(v => v.trim());

            this.typeOptions = this.allTypeValues.filter(opt =>
                cleaned.includes(opt.value) || cleaned.includes(opt.label)
            );

            if (this.typeOptions.length) {
                const agencyMeeting = this.typeOptions.find(
                    opt => opt.label === 'Agency Meeting'
                );

                this.activityType = agencyMeeting
                    ? agencyMeeting.value
                    : this.typeOptions[0].value;
            } else {
                this.activityType = null;
            }
        }
    }


    applyDefaultModeIfNeeded() {
        if (
            this.isPropertyConsultantIndirect &&
            this.defaultModeValue &&
            !this.modeOfMeeting
        ) {
            this.modeOfMeeting = this.defaultModeValue;
        }
    }

    handleAgencySearch(event) {
        const key = event.target.value;

        this.agencySearchKey = key;
        this.agencyIfNotAny = key;

        this.selectedAgencyId = null;
        this.isAgencySelectedFromLookup = false;

        if (!key || key.length < 2) {
            this.filteredAgencies = [];
            return;
        }

        searchAgencies({ searchKey: key })
            .then(data => {
                this.filteredAgencies = data.map(a => ({
                    id: a.Id,
                    name: a.Name
                }));
            })
            .catch(() => {
                this.filteredAgencies = [];
            });
    }



    loadAgencyFromContext() {
        if (this.objectApiName !== 'Agency__c' || !this.recordId) return;

        getAgencyById({ agencyId: this.recordId })
            .then(data => {
                if (data) {
                    this.selectedAgencyId = data.Id;
                    this.agencySearchKey = data.Name;
                    this.agencyIfNotAny = '';
                    this.agencyIfNotAny = data.Name;
                }
            });
    }

    handleProjectSearch(event) {
        const key = event.target.value;
        this.projectSearchKey = key;

        if (!key || key.length < 2) {
            this.filteredProjects = [];
            return;
        }

        searchProjects({ searchKey: key })
            .then(data => {
                this.filteredProjects = data
                    .filter(p => !this.selectedProjects.some(sel => sel.id === p.Id))
                    .map(p => ({
                        id: p.Id,
                        name: p.Name
                    }));
            })
            .catch(() => {
                this.filteredProjects = [];
            });
    }


    handleDesignationChange(e) {
        this.designation = e.detail.value;
    }

    handleModeChange(e) {
        this.modeOfMeeting = e.detail.value;

        if (!this.modeOfMeeting) {
            this.meetingStart = null;
            this.meetingEnd = null;
        }
        if (this.modeOfMeeting !== 'Online Meeting') {
            this.country = null;
        }
    }

    handleStatusChange(e) {
        this.activityStatus = e.detail.value;
    }

    handleTypeChange(e) {
        this.activityType = e.detail.value;
    }

    handleCommentsChange(e) {
        this.comments = e.target.value;
    }

    handleAgencySelect(event) {
        const { id, name } = event.currentTarget.dataset;

        this.selectedAgencyId = id;
        this.agencySearchKey = name;
        this.agencyIfNotAny = name;

        this.isAgencySelectedFromLookup = true;
        this.filteredAgencies = [];
    }

    handleProjectSelect(e) {
        const { id, name } = e.currentTarget.dataset;

        this.selectedProjects = [...this.selectedProjects, { id, name }];
        this.filteredProjects = [];
        this.projectSearchKey = '';

        const input = this.template.querySelector('[data-id="projectSearch"]');
        if (input) {
            input.setCustomValidity('');
            input.reportValidity();
        }
    }

    handleMeetingStartChange(event) {

        const newValue = event.target.value;
        if (!newValue) return;

        this.meetingStart = newValue;

        const selected = this.parseLocalDateTime(newValue);
        const now = new Date();

        const minDate = new Date();
        minDate.setDate(minDate.getDate() - this.pastDaysLimit);
        minDate.setSeconds(0, 0);

       if (selected < minDate) {
    event.target.setCustomValidity(
        `Value must be within the last ${this.pastDaysLimit} days`
    );
} else {
    event.target.setCustomValidity('');
}

        event.target.reportValidity();

        this.meetingEnd = undefined;

        setTimeout(() => {
            this.meetingEnd = newValue;
        }, 0);
    }

    parseLocalDateTime(value) {
        if (!value) return null;

        const [datePart, timePart] = value.split('T');
        const [year, month, day] = datePart.split('-').map(Number);
        const [hour, minute] = timePart.split(':').map(Number);

        return new Date(year, month - 1, day, hour, minute, 0, 0);
    }

    handleMeetingEndChange(event) {

        this.meetingEnd = event.target.value;
        if (!this.meetingEnd || !this.meetingStart) return;

        const start = this.parseLocalDateTime(this.meetingStart);
        const end = this.parseLocalDateTime(this.meetingEnd);

        if (end.getTime() < start.getTime()) {
            event.target.setCustomValidity(
                "End Date and Time cannot be before Start Date and Time"
            );
        } else {
            event.target.setCustomValidity('');
        }

        event.target.reportValidity();
    }

    handleRemoveProject(e) {
        this.selectedProjects =
            this.selectedProjects.filter(p => p.id !== e.target.name);
    }

    handleInputChange(e) {
        const field = e.target.dataset.field;
        const value = e.target.value;

        if (typeof value === 'string' && value.trim() === '') {
            e.target.setCustomValidity('This field cannot contain only blank spaces');
        } else {
            e.target.setCustomValidity('');
        }

        e.target.reportValidity();

        this[field] = value;
    }

    handleCountryChange(e) {
        this.country = e.detail.value;
    }

    handleDocumentUpload(evt) {

        const files = evt.detail.files;

        files.forEach(file => {

            validateAndDeleteFile({
                contentDocumentId: file.documentId,
                maxSizeBytes: this.MAX_FILE_SIZE
            }).then(valid => {

                if (valid) {

                    this.tempUploadedDocuments = [
                        ...this.tempUploadedDocuments,
                        {
                            documentId: file.documentId,
                            name: this.shortenFileName(file.name)
                        }
                    ];

                } else {
                    this.showToast('Error', 'Document exceeds 3MB and was removed', 'error');
                }

            });
        });
    }

    handlePhotoUpload(evt) {

        const file = evt.detail.files[0];

        validateAndDeleteFile({
            contentDocumentId: file.documentId,
            maxSizeBytes: this.MAX_FILE_SIZE
        }).then(valid => {

            if (valid) {

                this.tempUploadedPhotos = [{
                    documentId: file.documentId,
                    name: this.shortenFileName(file.name)
                }];

            } else {
                this.showToast('Error', 'Photo exceeds 3MB and was removed', 'error');
            }

        });
    }

    shortenFileName(name) {
        const maxLength = 20;
        if (!name) return '';
        return name.length > maxLength
            ? name.substring(0, maxLength) + '...'
            : name;
    }

    handleRemoveDocument(event) {

        const documentId = event.detail.name || event.target.name;

        deleteContentDocument({ contentDocumentId: documentId })
            .then(() => {

                this.tempUploadedDocuments =
                    this.tempUploadedDocuments.filter(d => d.documentId !== documentId);

                this.uploadedDocuments =
                    this.uploadedDocuments.filter(d => d.documentId !== documentId);

            });
    }

    handleRemovePhoto(event) {

        const documentId = event.detail.name || event.target.name;

        deleteContentDocument({ contentDocumentId: documentId })
            .then(() => {

                this.tempUploadedPhotos =
                    this.tempUploadedPhotos.filter(p => p.documentId !== documentId);

                this.uploadedPhotos =
                    this.uploadedPhotos.filter(p => p.documentId !== documentId);

            });
    }

    validateForm() {

        const inputs = this.template.querySelectorAll(
            'lightning-input, lightning-combobox, lightning-textarea'
        );

        let isValid = true;

        inputs.forEach(input => {

            if (input.dataset.id === 'projectSearch') return;

            if (input.value && typeof input.value === 'string') {
                if (input.value.trim() === '') {
                    input.setCustomValidity('This field cannot contain only blank spaces');
                    isValid = false;
                } else {
                    input.setCustomValidity('');
                }
            }

            if (!input.checkValidity()) {
                isValid = false;
            }

            input.reportValidity();
        });

        if (this.attendants && Number(this.attendants) <= 0) {
            this.showToast('Error', 'Number of Attendants must be greater than 0', 'error');
            return false;
        }

        return isValid;
    }

    validateMeetingDates() {
        if (this.meetingStart && this.meetingEnd) {
            const start = new Date(this.meetingStart);
            const end = new Date(this.meetingEnd);

            if (end < start) {
                this.showToast(
                    'Error',
                    "Meeting End Date and Time can't be before Meeting Start Date and Time",
                    'error'
                );
                return false;
            }
        }
        return true;
    }

    handleFinalSubmit() {

        if (!this.validateForm()) {
            return;
        }

        if (!this.validateMeetingDates()) {
            return;
        }

        if (!this.selectedAgencyId && !this.agencyIfNotAny) {
            this.showToast('Error', 'Agency Name is required', 'error');
            return;
        }

        if (
            (this.activityType === 'Agency Meeting' ||
                this.activityType === 'Site Visit') &&
            (!this.modeOfMeeting)
        ) {
            this.showToast('Error', 'Mode of Meeting is required', 'error');
            return;
        }

        if (
            this.activityType === 'Site Visit' &&
            this.selectedProjects.length === 0 &&
            !this.FutureProjects
        ) {
            this.showToast('Error', 'Project is required for Site Visit', 'error');
            return;
        }

        if (
            (this.activityType === 'Agent Query' ||
                this.activityType === 'Calls') &&
            !this.remarks
        ) {
            this.showToast('Error', 'Remarks are required', 'error');
            return;
        }

        if (
            (this.activityType === 'Agency Meeting' ||
                this.activityType === 'Site Visit') &&
            (!this.meetingStart || !this.meetingEnd)
        ) {
            this.showToast('Error', 'Start and End Dates are required', 'error');
            return;
        }

        if (
            this.tempUploadedPhotos.length === 0 &&
            !this.comments
        ) {
            this.showToast(
                'Error',
                'Comments are required when no photo is uploaded',
                'error'
            );
            return;
        }

        if (this.isPropertyConsultantIndirect && !this.tempUploadedPhotos.length) {
            this.showPhotoRequiredError = true;
            this.showToast('Error', 'Photo upload is mandatory', 'error');
            return;
        }

        if (this.isPropertyConsultantIndirect && !this.personYouMet?.trim()) {
            this.showToast('Error', 'Person You Met is required', 'error');
            return;
        }

        createRecord({
            agencyId: this.selectedAgencyId,
            subject: this.subject,
            agencyIfNotAny: this.agencyIfNotAny,
            personYouMet: this.personYouMet,
            designation: this.designation,
            email: this.email,
            modeOfMeeting: this.modeOfMeeting,
            meetingStart: this.meetingStart,
            meetingEnd: this.meetingEnd,
            activityStatus: this.activityStatus,
            activityType: this.activityType,
            attendants: this.attendants,
            FutureProjects: this.FutureProjects,
            remarks: this.remarks,
            selectedProjects: this.selectedProjectsString,
            country: this.country
        })

            .then(recordId => {

                this.recordIdCreated = recordId;

                const allDocs = [
                    ...this.tempUploadedDocuments,
                    ...this.tempUploadedPhotos
                ].map(f => f.documentId);

                if (allDocs.length) {
                    return linkFilesToRecord({
                        recordId,
                        contentDocumentIds: allDocs
                    }).then(() => {

                        this.uploadedDocuments = [...this.tempUploadedDocuments];
                        this.uploadedPhotos = [...this.tempUploadedPhotos];

                        this.fileUploaded =
                            this.uploadedDocuments.length > 0 ||
                            this.uploadedPhotos.length > 0;

                    });
                }
            })
            .then(() => updateComments({
                recordId: this.recordIdCreated,
                comments: this.comments
            }))
            .then(async () => {
                const createdId = this.recordIdCreated;

                await LightningAlert.open({
                    message: 'Activity created successfully',
                    theme: 'success',
                    label: 'Success'
                });

                this.resetForm();

                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: createdId,
                        objectApiName: 'Work_Log_Activity__c',
                        actionName: 'view'
                    }
                });
            })

            .catch(err => {
                this.showToast(
                    'Error',
                    err?.body?.message || 'Something went wrong',
                    'error'
                );
            });
    }

    resetForm() {

        if (!this.recordIdCreated) {

            const allTemp = [
                ...this.tempUploadedDocuments,
                ...this.tempUploadedPhotos
            ];

            allTemp.forEach(file => {
                deleteContentDocument({ contentDocumentId: file.documentId });
            });
        }
        this.tempUploadedDocuments = [];
        this.tempUploadedPhotos = [];

        this.subject = '';
        this.agencySearchKey = '';
        this.projectSearchKey = '';
        this.agencyIfNotAny = '';
        this.selectedAgencyId = null;

        this.personYouMet = '';
        this.designation = null;
        this.email = '';
        this.modeOfMeeting = null;
        this.meetingStart = null;
        this.meetingEnd = null;
        this.activityStatus = null;
        this.attendants = null;
        this.FutureProjects = '';
        this.remarks = '';
        this.comments = '';

        this.selectedProjects = [];
        this.filteredProjects = [];
        this.filteredAgencies = [];

        this.uploadedDocuments = [];
        this.uploadedPhotos = [];
        this.fileUploaded = false;
        this.showPhotoRequiredError = false;

        this.recordIdCreated = null;
        this.isAgencySelectedFromLookup = false;
        this.setDefaultActivityType();

        if (this.countryOptions?.length) {
            const uae = this.countryOptions.find(v =>
                v.label === 'United Arab Emirates'
            );
            this.country = uae ? uae.value : null;
        } else {
            this.country = null;
        }

        this.applyDefaultModeIfNeeded();
    }

    async showToast(title, message, variant) {
        await LightningAlert.open({
            message: message,
            theme: variant,
            label: title
        });
    }

}