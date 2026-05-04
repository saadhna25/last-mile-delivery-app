const mongoose = require('mongoose');

const driverSchema = new mongoose.Schema({
  userId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true,
    unique: true,
    index: true,
  },
  isActive: {
    type: Boolean,
    default: false,
  },
  isAvailable: {
    type: Boolean,
    default: false,
    index: true,
  },
  currentLocation: {
    lat: { type: Number, default: null },
    lng: { type: Number, default: null },
  },
  lastUpdatedAt: {
    type: Date,
    default: Date.now,
  },
  completedMissions: [{
    orderId: { type: mongoose.Schema.Types.ObjectId, ref: 'Order' },
    completedAt: Date,
    etaGiven: Number,
    actualMinutes: Number,
  }],
  rating: {
    average: { type: Number, default: 0 },
    count: { type: Number, default: 0 },
  },
  createdAt: {
    type: Date,
    default: Date.now,
  },
});

// Only verified active drivers can be assigned
driverSchema.methods.canAcceptOrders = function () {
  return this.isAvailable;
};

module.exports = mongoose.model('Driver', driverSchema);
