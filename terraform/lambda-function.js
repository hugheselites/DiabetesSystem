const https = require('https');
const http = require('http');

// Configuration from environment variables
const NIGHTSCOUT_URL = process.env.NIGHTSCOUT_URL;
const VOICE_MONKEY_TOKEN = process.env.VOICE_MONKEY_TOKEN;
const STALE_THRESHOLD_MINUTES = parseInt(process.env.STALE_THRESHOLD_MINUTES || '15');
const URGENT_THRESHOLD_MINUTES = parseInt(process.env.URGENT_THRESHOLD_MINUTES || '30');

/**
 * Make HTTP request
 */
function makeRequest(url, options = {}) {
    return new Promise((resolve, reject) => {
        const lib = url.startsWith('https:') ? https : http;
        const req = lib.request(url, options, (res) => {
            let data = '';
            res.on('data', chunk => data += chunk);
            res.on('end', () => {
                try {
                    const jsonData = JSON.parse(data);
                    resolve({ statusCode: res.statusCode, data: jsonData });
                } catch (e) {
                    resolve({ statusCode: res.statusCode, data: data });
                }
            });
        });
        
        req.on('error', reject);
        
        if (options.body) {
            req.write(options.body);
        }
        
        req.end();
    });
}

/**
 * Get latest glucose reading from Nightscout
 */
async function getLatestGlucose() {
    try {
        const response = await makeRequest(`${NIGHTSCOUT_URL}/api/v1/entries.json?count=1`);
        
        if (response.statusCode !== 200) {
            throw new Error(`Nightscout API returned status ${response.statusCode}`);
        }
        
        const entries = response.data;
        if (!entries || entries.length === 0) {
            throw new Error('No glucose entries found');
        }
        
        return entries[0];
    } catch (error) {
        console.error('Error fetching glucose data:', error);
        throw error;
    }
}

/**
 * Send alert to Voice Monkey (Alexa)
 */
async function sendVoiceMonkeyAlert(message, isUrgent = false) {
    if (!VOICE_MONKEY_TOKEN) {
        console.log('Voice Monkey token not configured, skipping Alexa alert');
        return;
    }
    
    try {
        const voiceMonkeyUrl = `https://api.voicemonkey.io/trigger`;
        const device = isUrgent ? 'urgent-glucose-alert' : 'glucose-alert';
        
        const payload = {
            access_token: VOICE_MONKEY_TOKEN,
            monkey: device,
            announcement: message
        };
        
        const options = {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify(payload)
        };
        
        const response = await makeRequest(voiceMonkeyUrl, options);
        
        if (response.statusCode === 200) {
            console.log('Voice Monkey alert sent successfully');
        } else {
            console.error('Voice Monkey alert failed:', response.statusCode, response.data);
        }
    } catch (error) {
        console.error('Error sending Voice Monkey alert:', error);
    }
}

/**
 * Check if glucose data is stale
 */
function isDataStale(lastReading) {
    const now = new Date();
    const readingTime = new Date(lastReading.dateString || lastReading.date);
    const minutesAgo = Math.floor((now - readingTime) / (1000 * 60));
    
    return {
        minutesAgo,
        isStale: minutesAgo >= STALE_THRESHOLD_MINUTES,
        isUrgent: minutesAgo >= URGENT_THRESHOLD_MINUTES
    };
}

/**
 * Format glucose value for display
 */
function formatGlucose(sgv, direction) {
    const arrows = {
        'Flat': '→',
        'FortyFiveUp': '↗',
        'SingleUp': '↑',
        'DoubleUp': '⇈',
        'FortyFiveDown': '↘',
        'SingleDown': '↓',
        'DoubleDown': '⇊',
        'NOT COMPUTABLE': '?',
        'RATE OUT OF RANGE': '?'
    };
    
    const arrow = arrows[direction] || '';
    return `${sgv} ${arrow}`.trim();
}

/**
 * Main Lambda handler
 */
exports.handler = async (event) => {
    console.log('Nightscout monitor starting...');
    
    try {
        // Get latest glucose reading
        const latestReading = await getLatestGlucose();
        console.log('Latest reading:', {
            sgv: latestReading.sgv,
            direction: latestReading.direction,
            date: latestReading.dateString || latestReading.date
        });
        
        // Check if data is stale
        const staleCheck = isDataStale(latestReading);
        console.log('Stale check:', staleCheck);
        
        if (staleCheck.isStale) {
            const glucoseValue = formatGlucose(latestReading.sgv, latestReading.direction);
            const minutesText = staleCheck.minutesAgo === 1 ? 'minute' : 'minutes';
            
            let message;
            if (staleCheck.isUrgent) {
                message = `URGENT: No new glucose data for ${staleCheck.minutesAgo} ${minutesText}. Last reading was ${glucoseValue}.`;
            } else {
                message = `WARNING: No new glucose data for ${staleCheck.minutesAgo} ${minutesText}. Last reading was ${glucoseValue}.`;
            }
            
            console.log('Sending alert:', message);
            
            // Send Voice Monkey alert
            await sendVoiceMonkeyAlert(message, staleCheck.isUrgent);
            
            return {
                statusCode: 200,
                body: JSON.stringify({
                    message: 'Alert sent',
                    staleMinutes: staleCheck.minutesAgo,
                    isUrgent: staleCheck.isUrgent,
                    lastGlucose: glucoseValue
                })
            };
        } else {
            console.log('Data is fresh, no alert needed');
            return {
                statusCode: 200,
                body: JSON.stringify({
                    message: 'Data is fresh',
                    minutesAgo: staleCheck.minutesAgo,
                    lastGlucose: formatGlucose(latestReading.sgv, latestReading.direction)
                })
            };
        }
        
    } catch (error) {
        console.error('Error in monitor function:', error);
        
        // Send error alert to Voice Monkey
        if (VOICE_MONKEY_TOKEN) {
            await sendVoiceMonkeyAlert('Error: Unable to check glucose data. Please check Nightscout system.', true);
        }
        
        return {
            statusCode: 500,
            body: JSON.stringify({
                message: 'Error checking glucose data',
                error: error.message
            })
        };
    }
};
