import {createElement} from '@lwc/engine-dom';
import OrderManagement from 'c/orderManagement';
import {getRecord} from 'lightning/uiRecordApi';
import { registerLdsTestWireAdapter } from '@salesforce/sfdx-lwc-jest';
import sendConfirmation from '@salesforce/apex/OrderConfirmationService.sendConfirmation';

jest.mock(
    '@salesforce/apex/OrderConfirmationService.sendConfirmation',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

describe('c-order-management', () => {
    const getRecordAdapter = registerLdsTestWireAdapter(getRecord);

    const mockOrder = {
        fields: {
            Status: {
                value: 'Activated'
            }
        }
    };

    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('renders the available products and order products components', () => {
        const element = createElement('c-order-management', {
            is: OrderManagement
        });

        document.body.appendChild(element);

        expect(
            element.shadowRoot.querySelector('c-available-products')
        ).not.toBeNull();

        expect(
            element.shadowRoot.querySelector('c-order-products')
        ).not.toBeNull();
    });

    it('refreshes order products when a product is added', async () => {
        const element = createElement('c-order-management', {
            is: OrderManagement
        });

        document.body.appendChild(element);

        const orderProducts = element.shadowRoot.querySelector('c-order-products');
        const refreshSpy = jest.spyOn(orderProducts, 'refresh');

        const availableProducts = element.shadowRoot.querySelector('c-available-products');

        availableProducts.dispatchEvent(new CustomEvent('productadded'));

        await Promise.resolve();

        expect(refreshSpy).toHaveBeenCalledTimes(1);
    });

    it('disables the confirm button when the order is activated', async () => {
        const element = createElement('c-order-management', {
            is: OrderManagement
        });

        element.recordId = '801000000000001AAA';
        document.body.appendChild(element);

        getRecordAdapter.emit(mockOrder);

        await Promise.resolve();
        await Promise.resolve();

        const confirmButton = element.shadowRoot.querySelector('lightning-button');

        expect(confirmButton.disabled).toBe(true);
    });

    it('confirms the order successfully', async () => {
        sendConfirmation.mockResolvedValue();

        const element = createElement('c-order-management', {
            is: OrderManagement
        });

        element.recordId = '801000000000001AAA';
        document.body.appendChild(element);

        const confirmButton = element.shadowRoot.querySelector('lightning-button');
        confirmButton.click();

        await Promise.resolve();
        await Promise.resolve();
        await Promise.resolve();

        expect(sendConfirmation).toHaveBeenCalledWith({
            orderId: '801000000000001AAA'
        });
    });

    it('handles confirmation errors', async () => {
        sendConfirmation.mockRejectedValue({
            body: {
                message: 'Confirmation failed'
            }
        });

        const element = createElement('c-order-management', {
            is: OrderManagement
        });

        element.recordId = '801000000000001AAA';
        document.body.appendChild(element);

        const confirmButton = element.shadowRoot.querySelector('lightning-button');
        confirmButton.click();

        await Promise.resolve();
        await Promise.resolve();
        await Promise.resolve();

        expect(sendConfirmation).toHaveBeenCalledWith({
            orderId: '801000000000001AAA'
        });
    });
});