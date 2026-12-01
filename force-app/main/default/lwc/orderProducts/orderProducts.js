import { LightningElement, api, wire } from 'lwc';
import getOrderItems from '@salesforce/apex/OrderProductController.getOrderItems';
import { refreshApex } from '@salesforce/apex';

export default class OrderProducts extends LightningElement {
    @api recordId;

    orderItems = [];
    error;
    wiredResult;

    @wire(getOrderItems, { orderId: '$recordId' })
    wiredOrderItems(result) {
        this.wiredResult = result;

        if (result.data) {
            this.orderItems = result.data;
            this.error = undefined;
        } else if (result.error) {
            this.error = result.error;
            this.orderItems = [];
        }
    }

    @api
    async refresh() {
        if (this.wiredResult) {
            await refreshApex(this.wiredResult);
        }
    }

    get hasOrderItems() {
        return this.orderItems.length > 0;
    }

    get errorMessage() {
        return this.error?.body?.message || this.error?.message || 'Unknown error';
    }
}