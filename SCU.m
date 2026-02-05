classdef SCU < handle
    % SCU - Driver for SmarAct SCU3D Manipulators (Open Loop/Current System)
    % Wraps Python pylablib drivers.
    
    properties (Access = public)
        Frequency (1,1) double = 1000
        Amplitude (1,1) double = 100
        
        % Calibration Factors
        StepFactorX = 0.529
        StepFactorY = 0.530
        CorrFactorX = 1.066
        CorrFactorY = 0.815
    end
    
    properties (Access = private)
        StageHandle
        ProbesHandle
        IsConnected (1,1) logical = false
    end

    methods
        function obj = SCU()
            % Constructor: Connects to Python devices
            try
                % Check if Python is loaded
                if count(py.sys.path, '') == 0
                    % Warning: Python might not be init. 
                    % If you have a specific init script, call it here.
                end
                
                fprintf('--- SCU: Initializing Python Drivers...\n');
                obj.StageHandle = py.pylablib.devices.SmarAct.SCU3D(0);
                obj.ProbesHandle = py.pylablib.devices.SmarAct.SCU3D(1);
                obj.IsConnected = true;
                fprintf('--- SCU: Connected.\n');
                
            catch ME
                warning('SCU Initialization Failed: %s', ME.message);
                obj.IsConnected = false;
            end
        end
        
        %% Movement Commands (Standardized Naming)
        function MoveX(obj, steps)
            if ~obj.IsConnected, return; end
            
            % Apply Calibration
            stepsAdjusted = steps * obj.StepFactorX;
            if stepsAdjusted < 0 
                stepsAdjusted = stepsAdjusted * obj.CorrFactorX;
            end
            
            % Axis 'x' on Stage (Negative logic preserved from old code)
            obj.MoveStageInternal('x', -stepsAdjusted);
        end

        function MoveY(obj, steps)
            if ~obj.IsConnected, return; end
            
            stepsAdjusted = steps * obj.StepFactorY;
            if stepsAdjusted > 0 
                stepsAdjusted = stepsAdjusted * obj.CorrFactorY;
            end
            
            obj.MoveStageInternal('y', stepsAdjusted);
        end

        function MoveTheta(obj, steps)
            if ~obj.IsConnected, return; end
            % Axis 'z' on Stage (Rotation)
            obj.MoveStageInternal('z', -steps);
        end

        function MoveLeftProbe(obj, steps)
            if ~obj.IsConnected, return; end
            obj.MoveProbesInternal('x', steps);
        end

        function MoveRightProbe(obj, steps)
            if ~obj.IsConnected, return; end
            obj.MoveProbesInternal('y', steps);
        end
        
        function Stop(obj)
            % Emergency Stop
            if ~obj.IsConnected, return; end
            try
                obj.StageHandle.stop();
                obj.ProbesHandle.stop();
            catch
            end
        end
    end

    methods (Access = private)
        function MoveStageInternal(obj, axisChar, steps)
            try
                obj.StageHandle.move_macrostep(axisChar, steps, obj.Amplitude, obj.Frequency);
                % Dynamic pause to wait for movement (Open Loop estimation)
                pause(abs(steps/50)); 
            catch ME
                fprintf(2, 'SCU Stage Error: %s\n', ME.message);
            end
        end

        function MoveProbesInternal(obj, axisChar, steps)
            try
                obj.ProbesHandle.move_macrostep(axisChar, steps, obj.Amplitude, obj.Frequency);
                % pause(abs(steps/100)); % Uncomment if needed
            catch ME
                fprintf(2, 'SCU Probe Error: %s\n', ME.message);
            end
        end
    end
end